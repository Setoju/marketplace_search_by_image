class OutboundClickEvent < ApplicationRecord
  belongs_to :image_search_request, optional: true

  validates :marketplace_code, presence: true
  validates :destination_url, presence: true
  validates :clicked_at, presence: true
end
