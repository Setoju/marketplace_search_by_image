require "test_helper"

class ProductCandidatePresenterTest < ActiveSupport::TestCase
  test "maps candidate fields to json payload" do
    candidate = OpenStruct.new(
      marketplace_display_name: "prom.ua",
      product_title: "Nike Air Jordan",
      thumbnail_url: "https://img.example/1.jpg",
      destination_url: "https://shop.example/p/1",
      price: "1999",
      currency: "UAH",
      rank_position: 3
    )

    payload = ProductCandidatePresenter.new(candidate).as_json

    assert_equal "prom.ua", payload["marketplace"]
    assert_equal "Nike Air Jordan", payload["title"]
    assert_equal "https://img.example/1.jpg", payload["thumbnail_url"]
    assert_equal "https://shop.example/p/1", payload["url"]
    assert_equal "1999", payload["price"]
    assert_equal "UAH", payload["currency"]
    assert_equal 3, payload["rank"]
  end
end
