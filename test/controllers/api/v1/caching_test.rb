require "test_helper"

module Api
  module V1
    class CachingTest < ActionDispatch::IntegrationTest
      setup do
        @original_perform_caching = Api::V1::BaseController.perform_caching
        @original_cache_store = Rails.cache
        Api::V1::BaseController.perform_caching = true
        Rails.cache = ActiveSupport::Cache::MemoryStore.new
      end

      teardown do
        Api::V1::BaseController.perform_caching = @original_perform_caching
        Rails.cache = @original_cache_store
      end

      test "GET /api/v1/stats returns ETag and 304 Not Modified when fresh" do
        get api_v1_stats_url
        assert_response :success
        etag = response.headers["ETag"]
        assert_not_nil etag
        assert_includes response.headers["Cache-Control"], "must-revalidate"

        get api_v1_stats_url, headers: { "If-None-Match" => etag }
        assert_response :not_modified
      end

      test "GET /api/v1/stats invalidates ETag when a TodoList is created" do
        get api_v1_stats_url
        assert_response :success
        old_etag = response.headers["ETag"]

        TodoList.create!(title: "Cache Busting List")

        get api_v1_stats_url, headers: { "If-None-Match" => old_etag }
        assert_response :success
        assert_not_equal old_etag, response.headers["ETag"]
      end

      test "GET /api/v1/projects/:id invalidates when child TodoList is updated" do
        project = Project.create!(name: "Cached Project")
        todo_list = TodoList.create!(title: "Child List", project: project)

        get api_v1_project_url(project)
        assert_response :success
        old_etag = response.headers["ETag"]

        todo_list.update!(title: "Updated Child List")

        get api_v1_project_url(project), headers: { "If-None-Match" => old_etag }
        assert_response :success
        assert_not_equal old_etag, response.headers["ETag"]
      end

      test "caching is bypassed when perform_caching is false" do
        Api::V1::BaseController.perform_caching = false

        get api_v1_stats_url
        assert_response :success
        assert_not_includes response.headers["Cache-Control"].to_s, "must-revalidate"
      end
    end
  end
end
