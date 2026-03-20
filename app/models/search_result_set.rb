class SearchResultSet < ApplicationRecord
  belongs_to :image_search_request

  validates :providers_attempted_count, numericality: { greater_than: 0 }
  validates :providers_succeeded_count, numericality: { greater_than_or_equal_to: 0 }
  validate :providers_succeeded_within_attempted

  private

  def providers_succeeded_within_attempted
    return if providers_attempted_count.blank? || providers_succeeded_count.blank?
    return if providers_succeeded_count <= providers_attempted_count

    errors.add(:providers_succeeded_count, "must be less than or equal to providers_attempted_count")
  end
end
