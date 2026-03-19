class MarketplaceAggregationService < ApplicationService
  class Error < StandardError; end

  def initialize(image_blob:, upload_filename: nil)
    @image_blob = image_blob
    @upload_filename = upload_filename
  end

  def call
    description = nil
    description = ImageDescriptionService.call(image_blob: image_blob)
    scrape_error = nil
    scraped_items = adapter.call(query: description, limit: 30)
    if scraped_items.empty?
      fallback_query = fallback_query_for(description)
      scraped_items = adapter.call(query: fallback_query, limit: 30) if fallback_query.present?
    end
    ranked_items = fallback_ranked(scraped_items)

    Rails.logger.info("marketplace_aggregation query=\"#{description}\" scraped=#{scraped_items.size} ranked=#{ranked_items.size}")

    provider_succeeded = scraped_items.any?

    {
      query_description: description,
      items: ranked_items,
      providers_attempted_count: 1,
      providers_succeeded_count: provider_succeeded ? 1 : 0,
      failed_providers: provider_succeeded ? [] : ["prom_ua"],
      error_message: scrape_error
    }
  rescue => e
    {
      query_description: description,
      items: [],
      providers_attempted_count: 1,
      providers_succeeded_count: 0,
      failed_providers: ["prom_ua"],
      error_message: e.message
    }
  end

  private

  attr_reader :image_blob, :upload_filename

  def adapter
    @adapter ||= MarketplaceAdapters::PromUaAdapter.new
  end

  def fallback_query_for(description)
    normalized = description.to_s.downcase
    return "кросівки" if normalized.include?("jordan") || normalized.include?("sneaker")

    "взуття"
  end

  def fallback_ranked(items)
    Array(items)
      .first(10)
      .each_with_index
      .map { |item, index| item.merge(similarity_score: item[:similarity_score].to_f, rank_position: index + 1) }
  end
end
