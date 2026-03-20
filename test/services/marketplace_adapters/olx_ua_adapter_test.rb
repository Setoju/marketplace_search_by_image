require "test_helper"

class MarketplaceAdapters::OlxUaAdapterTest < ActiveSupport::TestCase
  FakeResponse = Struct.new(:body, :ok) do
    def success?
      ok
    end
  end

  test "returns parsed items from html" do
    adapter = MarketplaceAdapters::OlxUaAdapter.new
    html = <<~HTML
      <div data-cy="l-card">
        <a href="/uk/d/obyavlenie/nike-shoes-ID123.html"></a>
        <div data-testid="ad-card-title"><h4>Nike Shoes</h4></div>
        <p data-testid="ad-price">2 300 грн.</p>
        <img src="https://cdn.example/nike.jpg" />
      </div>
    HTML
    response = FakeResponse.new(html, true)
    client = Object.new
    client.define_singleton_method(:get) do |*|
      response
    end

    items = with_stubbed_method(adapter, :client, client) { adapter.call(query: "nike shoes", limit: 10) }

    assert_equal 1, items.size
    assert_equal "olx.ua", items.first[:marketplace_code]
    assert_equal "Nike Shoes", items.first[:product_title]
    assert_equal "UAH", items.first[:currency]
    assert_in_delta 2300.0, items.first[:price], 0.001

  end

  test "returns empty list on network failure" do
    adapter = MarketplaceAdapters::OlxUaAdapter.new
    client = Object.new
    def client.get(*)
      raise Faraday::ConnectionFailed, "boom"
    end

    items = with_stubbed_method(adapter, :client, client) { adapter.call(query: "nike shoes", limit: 10) }

    assert_equal [], items
  end
end
