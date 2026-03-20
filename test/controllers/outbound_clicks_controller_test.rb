require "test_helper"

class OutboundClicksControllerTest < ActionDispatch::IntegrationTest
  test "POST /outbound_clicks creates click event" do
    with_stubbed_method(OutboundClickEvent, :create!, true) do
      post outbound_clicks_path, params: {
        request_id: "req-1",
        marketplace: "prom",
        url: "https://example.com/item/1"
      }
    end

    assert_response :created
  end

  test "POST /outbound_clicks returns unprocessable entity on validation failure" do
    record = OutboundClickEvent.new
    error = ActiveRecord::RecordInvalid.new(record)

    with_stubbed_method(OutboundClickEvent, :create!, implementation: ->(*) { raise error }) do
      post outbound_clicks_path, params: {
        request_id: "req-1",
        marketplace: "prom",
        url: ""
      }
    end

    assert_response :unprocessable_entity
  end
end
