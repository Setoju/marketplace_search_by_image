require "test_helper"

class ProductCandidateTest < ActiveSupport::TestCase
  def build_request
    ImageSearchRequest.create!(
      submitted_at: Time.current,
      upload_filename: "sample.jpg",
      upload_content_type: "image/jpeg",
      upload_size_bytes: 1024,
      status: :completed
    )
  end

  def valid_attributes
    {
      image_search_request: build_request,
      marketplace_code: "prom",
      marketplace_display_name: "prom.ua",
      product_title: "Sneakers",
      destination_url: "https://example.com/product/1",
      similarity_score: 0.95,
      rank_position: 1
    }
  end

  test "is valid with required fields" do
    candidate = ProductCandidate.new(valid_attributes)

    assert candidate.valid?
  end

  test "is invalid without marketplace code" do
    candidate = ProductCandidate.new(valid_attributes.merge(marketplace_code: nil))

    assert_not candidate.valid?
    assert_includes candidate.errors[:marketplace_code], "can't be blank"
  end

  test "is invalid without positive rank" do
    candidate = ProductCandidate.new(valid_attributes.merge(rank_position: 0))

    assert_not candidate.valid?
    assert_includes candidate.errors[:rank_position], "must be greater than 0"
  end
end
