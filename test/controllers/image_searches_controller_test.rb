require "test_helper"

class ImageSearchesControllerTest < ActionDispatch::IntegrationTest
  Result = Struct.new(:request_id, :results, :status, :query_description, :errors, keyword_init: true)

  test "GET /image_searches/new succeeds" do
    get new_image_search_path

    assert_response :success
  end

  test "POST /image_searches returns bad request when service has errors and no request id" do
    result = Result.new(request_id: nil, results: [], status: nil, query_description: nil, errors: ["bad file"])

    with_stubbed_method(ProcessRequest, :call, result) do
      post image_searches_path, params: { image: nil }
    end

    assert_response :bad_request
  end

  test "POST /image_searches returns success on completed result" do
    result = Result.new(request_id: "req-1", results: [], status: "completed", query_description: "nike", errors: [])

    with_stubbed_method(ProcessRequest, :call, result) do
      post image_searches_path, params: { image: nil }
    end

    assert_response :success
  end
end
