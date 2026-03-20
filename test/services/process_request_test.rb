require "test_helper"
require "stringio"

class ProcessRequestTest < ActiveSupport::TestCase
  UploadedFile = Struct.new(:original_filename, :content_type, :size, :tempfile)

  def uploaded_file
    UploadedFile.new("query.jpg", "image/jpeg", 1000, StringIO.new("img-data"))
  end

  def valid_item(rank: 1)
    {
      marketplace_code: "prom",
      marketplace_display_name: "prom.ua",
      product_title: "Item #{rank}",
      thumbnail_url: "https://img.example/#{rank}.jpg",
      destination_url: "https://prom.ua/ua/p#{rank}.html",
      similarity_score: 0.9,
      rank_position: rank,
      source_response_id: "src-#{rank}"
    }
  end

  test "returns completed result and persists metadata" do
    fake_blob = Object.new
    fake_blob.define_singleton_method(:purge_later) { true }

    with_stubbed_method(ImageUploadValidationService, :call, true) do
      with_stubbed_method(ActiveStorage::Blob, :create_and_upload!, fake_blob) do
        with_stubbed_method(MarketplaceAggregationService, :call, {
          query_description: "nike jordan",
          items: [valid_item(rank: 1)],
          providers_attempted_count: 2,
          providers_succeeded_count: 1,
          failed_providers: [],
          error_message: nil
        }) do
          result = ProcessRequest.call(uploaded_file: uploaded_file, client_ip: "127.0.0.1")

          assert_equal "completed", result.status
          assert_equal "nike jordan", result.query_description
          assert_equal 1, result.results.size
          assert_equal [], result.errors

          request = ImageSearchRequest.find(result.request_id)
          assert_equal "completed", request.status
          assert_equal 1, request.product_candidates.count
        end
      end
    end
  end

  test "returns no_results when aggregation has no items" do
    fake_blob = Object.new
    fake_blob.define_singleton_method(:purge_later) { true }

    with_stubbed_method(ImageUploadValidationService, :call, true) do
      with_stubbed_method(ActiveStorage::Blob, :create_and_upload!, fake_blob) do
        with_stubbed_method(MarketplaceAggregationService, :call, {
          query_description: "nike jordan",
          items: [],
          providers_attempted_count: 2,
          providers_succeeded_count: 0,
          failed_providers: ["prom"],
          error_message: nil
        }) do
          result = ProcessRequest.call(uploaded_file: uploaded_file, client_ip: "127.0.0.1")

          assert_equal "no_results", result.status
          assert_equal [], result.results
        end
      end
    end
  end

  test "returns bad request result when validation fails" do
    with_stubbed_method(
      ImageUploadValidationService,
      :call,
      implementation: ->(*) { raise ImageUploadValidationService::ValidationError, "bad file" }
    ) do
      result = ProcessRequest.call(uploaded_file: uploaded_file, client_ip: "127.0.0.1")

      assert_nil result.request_id
      assert_equal ["bad file"], result.errors
    end
  end

  test "marks request failed when unexpected exception occurs" do
    fake_blob = Object.new
    fake_blob.define_singleton_method(:purge_later) { true }

    with_stubbed_method(ImageUploadValidationService, :call, true) do
      with_stubbed_method(ActiveStorage::Blob, :create_and_upload!, fake_blob) do
        with_stubbed_method(MarketplaceAggregationService, :call, implementation: ->(*) { raise "network down" }) do
          result = ProcessRequest.call(uploaded_file: uploaded_file, client_ip: "127.0.0.1")

          assert_nil result.request_id
          assert_match(/network down/, result.errors.first)

          request = ImageSearchRequest.order(created_at: :desc).first
          assert_equal "failed", request.status
          assert_equal "RuntimeError", request.error_code
          assert_equal "network down", request.error_message
        end
      end
    end
  end
end
