module Api
  module V1
    class StatsController < BaseController
      def show
        version = [
          TodoList.maximum(:updated_at)&.to_fs(:nsec),
          TodoList.count,
          Project.maximum(:updated_at)&.to_fs(:nsec),
          Project.count,
          ActiveStorage::Attachment.where(record_type: "TodoList").count
        ]

        render_cached_json(cache_key: [ "api/v1/stats", *version ], etag: version) do
          {
            total_todo_lists: TodoList.count,
            standalone_todo_lists: TodoList.standalone.count,
            pinned_todo_lists: TodoList.where(pinned: true).count,
            total_projects: Project.count,
            total_attachments: ActiveStorage::Attachment.where(record_type: "TodoList").count
          }
        end
      end
    end
  end
end
