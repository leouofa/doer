module Api
  module V1
    class OpenapiController < BaseController
      def show
        schema_path = Rails.root.join("config", "openapi.json")
        if File.exist?(schema_path)
          if api_cache_enabled?
            mtime = File.mtime(schema_path)
            expires_in 0, public: true, must_revalidate: true
            return unless stale?(etag: mtime.to_fs(:nsec), last_modified: mtime, public: true)
          end
          render file: schema_path, content_type: "application/json"
        else
          render_error("OpenAPI specification file not found", status: :not_found)
        end
      end
    end
  end
end
