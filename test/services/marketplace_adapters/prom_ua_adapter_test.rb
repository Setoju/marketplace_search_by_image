require "test_helper"

class MarketplaceAdapters::PromUaAdapterTest < ActiveSupport::TestCase
  FakeResponse = Struct.new(:body, :ok) do
    def success?
      ok
    end
  end

  test "returns parsed items from html" do
    adapter = MarketplaceAdapters::PromUaAdapter.new
    html = <<~HTML
      <ul>
        <li>
          <a href="/ua/p123456-nike-air.html" title="Nike Air">Nike Air</a>
          <div data-qaid="product_price" data-qaprice="1999" data-qacurrency="UAH"></div>
          <img src="https://images.prom.ua/123.jpg" />
        </li>
      </ul>
    HTML
    response = FakeResponse.new(html, true)
    client = Object.new
    client.define_singleton_method(:get) do |*|
      response
    end

    items = with_stubbed_method(adapter, :client, client) { adapter.call(query: "nike", limit: 10) }

    assert_equal 1, items.size
    assert_equal "prom.ua", items.first[:marketplace_code]
    assert_equal "Nike Air", items.first[:product_title]
    assert_equal "https://prom.ua/ua/p123456-nike-air.html", items.first[:destination_url]
    assert_equal 1999.0, items.first[:price]
    assert_equal "UAH", items.first[:currency]

  end

  test "returns empty list when provider request fails" do
    adapter = MarketplaceAdapters::PromUaAdapter.new
    response = FakeResponse.new("", false)
    client = Object.new
    client.define_singleton_method(:get) do |*|
      response
    end

    items = with_stubbed_method(adapter, :client, client) { adapter.call(query: "nike", limit: 10) }

    assert_equal [], items
  end
end
