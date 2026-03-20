class ImageSearchRequest < ApplicationRecord
  enum :status, {
    received: "received",
    validating: "validating",
    searching: "searching",
    completed: "completed",
    no_results: "no_results",
    failed: "failed",
    rate_limited: "rate_limited"
  }

  has_one :search_result_set, dependent: :destroy
  has_many :product_candidates, dependent: :destroy

  validates :upload_size_bytes, numericality: { less_than_or_equal_to: 10.megabytes }
  validates :upload_content_type, inclusion: { in: %w[image/jpeg image/png image/webp] }
end
