require "test_helper"

class OutboundClickEventTest < ActiveSupport::TestCase
  test "is valid with required fields" do
    record = OutboundClickEvent.new(
      marketplace_code: "prom",
      destination_url: "https://example.com/product/1",
      clicked_at: Time.current
    )

    assert record.valid?
  end

  test "is invalid without destination url" do
    record = OutboundClickEvent.new(
      marketplace_code: "prom",
      destination_url: nil,
      clicked_at: Time.current
    )

    assert_not record.valid?
    assert_includes record.errors[:destination_url], "can't be blank"
  end
end
