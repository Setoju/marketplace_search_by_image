require "test_helper"

class ImageSearchMetadataServiceTest < ActiveSupport::TestCase
  def build_request
    ImageSearchRequest.create!(
      submitted_at: Time.current,
      upload_filename: "sample.jpg",
      upload_content_type: "image/jpeg",
      upload_size_bytes: 1024,
      status: :searching
    )
  end

  test "creates result set and candidates" do
    request = build_request
    aggregation_result = {
      providers_attempted_count: 2,
      providers_succeeded_count: 1,
      items: [
        {
          marketplace_code: "prom",
          marketplace_display_name: "prom.ua",
          product_title: "Nike Air Jordan",
          thumbnail_url: "https://img.example/1.jpg",
          destination_url: "https://prom.ua/ua/p123-test.html",
          similarity_score: 0.88,
          rank_position: 1,
          source_response_id: "src-1"
        }
      ]
    }

    result_set = ImageSearchMetadataService.call(
      request_record: request,
      aggregation_result: aggregation_result,
      no_results: false
    )

    assert_equal request.id, result_set.image_search_request_id
    assert_equal 1, request.product_candidates.count
    assert_equal "Nike Air Jordan", request.product_candidates.first.product_title
    assert_equal 1, result_set.returned_candidates_count
  end
end
