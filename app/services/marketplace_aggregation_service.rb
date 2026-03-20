class MarketplaceAggregationService < ApplicationService
  class Error < StandardError; end

  def initialize(image_blob:, upload_filename: nil)
    @image_blob = image_blob
    @upload_filename = upload_filename
  end

  def call
    queries = ImageDescriptionService.call(image_blob: image_blob)
    
    scraped_items = []
    failed_providers = []
    providers_succeeded = Set.new
    scrape_error = nil
    mutex = Mutex.new

    threads = []

    adapter_classes.each do |adapter_class|
      queries.each do |query|
        threads << Thread.new do
          adapter = adapter_class.new
          provider_name = adapter_name(adapter_class)
          
          begin
            items = adapter.call(query: query, limit: 10)
            if items.empty?
              fallback_query = fallback_query_for(query)
              items = adapter.call(query: fallback_query, limit: 10) if fallback_query.present?
            end

            mutex.synchronize do
              if items.any?
                scraped_items.concat(items)
                providers_succeeded.add(provider_name)
              else
                failed_providers << provider_name
              end
            end
          rescue => e
            mutex.synchronize do
              scrape_error ||= e.message
              failed_providers << provider_name
            end
          end
        end
      end
    end

    threads.each(&:join)

    failed_providers = failed_providers.uniq - providers_succeeded.to_a
    description_summary = queries.join(", ")
    
    # De-duplicate items that might be found by different queries
    unique_items = scraped_items.uniq { |item| item[:url] || item[:id] || item }
    ranked_items = fallback_ranked(unique_items)

    Rails.logger.info("marketplace_aggregation queries=\"#{description_summary}\" scraped=#{unique_items.size} ranked=#{ranked_items.size}")

    {
      query_description: description_summary,
      items: ranked_items,
      providers_attempted_count: adapter_classes.size,
      providers_succeeded_count: providers_succeeded.size,
      failed_providers: failed_providers,
      error_message: scrape_error
    }
  rescue => e
    {
      query_description: defined?(queries) ? queries&.join(", ") : nil,
      items: [],
      providers_attempted_count: adapter_classes.size,
      providers_succeeded_count: 0,
      failed_providers: adapter_classes.map { |klass| adapter_name(klass) },
      error_message: e.message
    }
  end

  private

  attr_reader :image_blob, :upload_filename

  def adapter_classes
    @adapter_classes ||= Dir[Rails.root.join("app", "services", "marketplace_adapters", "*_adapter.rb")].map do |file|
      "MarketplaceAdapters::#{File.basename(file, ".rb").camelize}".constantize
    end
  end

  def adapter_name(klass)
    klass.name.demodulize.underscore.sub("_adapter", "")
  end

  def fallback_query_for(description)
    normalized = description.to_s.downcase
    return "кросівки" if normalized.include?("jordan") || normalized.include?("sneaker")

    "взуття"
  end

  def fallback_ranked(items)
    Array(items)
      .first(20)
      .each_with_index
      .map { |item, index| item.merge(similarity_score: item[:similarity_score].to_f, rank_position: index + 1) }
  end
end
