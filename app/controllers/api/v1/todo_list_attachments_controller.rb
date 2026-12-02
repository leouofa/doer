module Api
  module V1
    class TodoListAttachmentsController < BaseController
      before_action :set_todo_list

      def index
        render_cached_json(
          cache_key: [ "api/v1/todo_list_attachments/index", @todo_list.cache_key_with_version, @todo_list.files.count ],
          etag: [ @todo_list, @todo_list.files.count ],
          last_modified: @todo_list.updated_at
        ) do
          {
            attachments: @todo_list.files.map { |file| attachment_json(file) }
          }
        end
      end

      def create
        if params[:files].blank?
          return render_error("No files provided for attachment", status: :bad_request)
        end

        @todo_list.files.attach(params[:files])
        @todo_list.touch

        render json: {
          status: "ok",
          attachments: @todo_list.files.map { |file| attachment_json(file) }
        }, status: :created
      end

      def destroy
        attachment = @todo_list.files.find(params[:attachment_id])
        attachment.purge
        @todo_list.touch

        render json: {
          status: "ok",
          message: "Attachment removed successfully"
        }
      end

      private

      def set_todo_list
        @todo_list = TodoList.find(params[:id])
      end
    end
  end
end
