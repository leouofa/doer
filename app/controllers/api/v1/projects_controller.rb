module Api
  module V1
    class ProjectsController < BaseController
      before_action :set_project, only: %i[show update destroy]

      def index
        scope = Project.order(:name)
        if params[:q].present?
          query = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)}%"
          scope = scope.where("name ILIKE :q OR description ILIKE :q", q: query)
        end

        version = [
          Project.maximum(:updated_at)&.to_fs(:nsec),
          Project.count,
          params[:q].to_s,
          params[:limit].to_s,
          params[:offset].to_s
        ]

        render_cached_json(cache_key: [ "api/v1/projects/index", *version ], etag: version) do
          paginated_projects, meta = paginate_scope(scope)
          {
            projects: paginated_projects.map { |project| project_json(project) },
            meta: meta
          }
        end
      end

      def show
        render_cached_json(
          cache_key: [ "api/v1/projects/show", @project.cache_key_with_version ],
          etag: @project,
          last_modified: @project.updated_at
        ) do
          project_json(@project, include_todo_lists: true)
        end
      end

      def create
        project = Project.new(project_params)
        if project.save
          render json: project_json(project), status: :created
        else
          render_error("Validation failed", status: :unprocessable_entity, details: project.errors.full_messages)
        end
      end

      def update
        if @project.update(project_params)
          render json: project_json(@project)
        else
          render_error("Validation failed", status: :unprocessable_entity, details: @project.errors.full_messages)
        end
      end

      def destroy
        @project.destroy
        render json: { status: "ok", message: "Project deleted successfully" }
      end

      private

      def set_project
        @project = Project.find(params[:id])
      end

      def project_params
        payload = params[:project].is_a?(ActionController::Parameters) ? params[:project] : params
        payload.permit(:name, :description)
      end
    end
  end
end
