class ProductCandidatePresenter
  def initialize(candidate)
    @candidate = candidate
  end

  def as_json(*)
    {
      "marketplace" => candidate.marketplace_display_name,
      "title" => candidate.product_title,
      "thumbnail_url" => candidate.thumbnail_url,
      "url" => candidate.destination_url,
      "price" => candidate.price,
      "currency" => candidate.currency,
      "rank" => candidate.rank_position
    }
  end

  private

  attr_reader :candidate
end
