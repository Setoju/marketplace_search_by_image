require "test_helper"

class PurgeImageSearchMetadataJobTest < ActiveJob::TestCase
  def create_request(submitted_at:)
    ImageSearchRequest.create!(
      submitted_at: submitted_at,
      upload_filename: "sample.jpg",
      upload_content_type: "image/jpeg",
      upload_size_bytes: 1024,
      status: :completed
    )
  end

  def create_candidate_for(request)
    ProductCandidate.create!(
      image_search_request: request,
      marketplace_code: "prom",
      marketplace_display_name: "prom.ua",
      product_title: "Old item",
      destination_url: "https://prom.ua/ua/p123.html",
      similarity_score: 0.9,
      rank_position: 1,
      source_response_id: SecureRandom.hex(6)
    )
  end

  def create_result_set_for(request)
    SearchResultSet.create!(
      image_search_request: request,
      providers_attempted_count: 1,
      providers_succeeded_count: 1,
      total_candidates_count: 1,
      returned_candidates_count: 1,
      no_results: false,
      completed_at: Time.current
    )
  end

  test "purges stale metadata and preserves recent records" do
    old_request = create_request(submitted_at: 31.days.ago)
    recent_request = create_request(submitted_at: 5.days.ago)

    create_candidate_for(old_request)
    create_result_set_for(old_request)
    create_candidate_for(recent_request)
    create_result_set_for(recent_request)

    old_click = OutboundClickEvent.create!(
      image_search_request: old_request,
      marketplace_code: "prom",
      destination_url: "https://prom.ua/ua/p123.html",
      clicked_at: 31.days.ago
    )
    recent_click = OutboundClickEvent.create!(
      image_search_request: recent_request,
      marketplace_code: "prom",
      destination_url: "https://prom.ua/ua/p999.html",
      clicked_at: 1.day.ago
    )

    PurgeImageSearchMetadataJob.perform_now

    assert_not ImageSearchRequest.exists?(old_request.id)
    assert ImageSearchRequest.exists?(recent_request.id)
    assert_not OutboundClickEvent.exists?(old_click.id)
    assert OutboundClickEvent.exists?(recent_click.id)
    assert_equal 1, ProductCandidate.where(image_search_request_id: recent_request.id).count
    assert_equal 1, SearchResultSet.where(image_search_request_id: recent_request.id).count
  end
end
