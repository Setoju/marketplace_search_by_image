require "test_helper"

class SearchResultSetTest < ActiveSupport::TestCase
  def build_request
    ImageSearchRequest.create!(
      submitted_at: Time.current,
      upload_filename: "sample.jpg",
      upload_content_type: "image/jpeg",
      upload_size_bytes: 1024,
      status: :completed
    )
  end

  test "is valid when succeeded providers are within attempted providers" do
    set = SearchResultSet.new(
      image_search_request: build_request,
      providers_attempted_count: 2,
      providers_succeeded_count: 1,
      total_candidates_count: 1,
      returned_candidates_count: 1,
      completed_at: Time.current
    )

    assert set.valid?
  end

  test "is invalid when succeeded providers exceed attempted providers" do
    set = SearchResultSet.new(
      image_search_request: build_request,
      providers_attempted_count: 1,
      providers_succeeded_count: 2,
      total_candidates_count: 0,
      returned_candidates_count: 0,
      completed_at: Time.current
    )

    assert_not set.valid?
    assert_includes set.errors[:providers_succeeded_count], "must be less than or equal to providers_attempted_count"
  end
end
