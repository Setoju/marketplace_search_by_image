class ProductCandidate < ApplicationRecord
  belongs_to :image_search_request

  validates :marketplace_code, presence: true
  validates :product_title, presence: true
  validates :destination_url, presence: true
  validates :similarity_score, numericality: true
  validates :rank_position, numericality: { greater_than: 0 }
end
