require "test_helper"

class MarketplaceAggregationServiceTest < ActiveSupport::TestCase
  class SuccessAdapter
    def call(query:, limit:)
      [
        {
          marketplace_code: "prom",
          product_title: "Item #{query}",
          destination_url: "https://prom.ua/ua/p123-#{query.parameterize}.html",
          similarity_score: "0.8"
        }
      ]
    end
  end

  class EmptyAdapter
    def call(query:, limit:)
      []
    end
  end

  class FailingAdapter
    def call(query:, limit:)
      raise "adapter failed"
    end
  end

  test "aggregates provider responses and ranks unique items" do
    service = MarketplaceAggregationService.new(image_blob: OpenStruct.new)

    with_stubbed_method(ImageDescriptionService, :call, ["Nike Air", "Jordan 1"]) do
      result = with_stubbed_method(service, :adapter_classes, [SuccessAdapter, EmptyAdapter]) { service.call }

      assert_equal "Nike Air, Jordan 1", result[:query_description]
      assert_equal 2, result[:providers_attempted_count]
      assert_equal 1, result[:providers_succeeded_count]
      assert_equal 2, result[:items].size
      assert_equal 1, result[:items][0][:rank_position]
      assert_equal 2, result[:items][1][:rank_position]
      assert_in_delta 0.8, result[:items][0][:similarity_score], 0.0001
      assert_includes result[:failed_providers], "empty"
    end
  end

  test "captures scrape errors and still returns payload" do
    service = MarketplaceAggregationService.new(image_blob: OpenStruct.new)

    with_stubbed_method(ImageDescriptionService, :call, ["query"]) do
      result = with_stubbed_method(service, :adapter_classes, [FailingAdapter]) { service.call }

      assert_equal "adapter failed", result[:error_message]
      assert_equal 0, result[:providers_succeeded_count]
      assert_equal ["failing"], result[:failed_providers]
    end
  end

  test "returns fallback payload when a fatal error occurs" do
    service = MarketplaceAggregationService.new(image_blob: OpenStruct.new)

    with_stubbed_method(ImageDescriptionService, :call, implementation: ->(*) { raise "description failed" }) do
      result = with_stubbed_method(service, :adapter_classes, [SuccessAdapter]) { service.call }

      assert_equal [], result[:items]
      assert_equal 0, result[:providers_succeeded_count]
      assert_equal ["success"], result[:failed_providers]
      assert_equal "description failed", result[:error_message]
    end
  end
end
