require "test_helper"

class ImageDescriptionServiceTest < ActiveSupport::TestCase
  FakeResponse = Struct.new(:status, :body, :ok) do
    def success?
      ok
    end
  end

  def with_env(vars)
    old_values = vars.keys.index_with { |key| ENV[key] }
    vars.each { |key, value| ENV[key] = value }
    yield
  ensure
    old_values.each { |key, value| ENV[key] = value }
  end

  def blob
    OpenStruct.new(content_type: "image/jpeg", download: "image-bytes")
  end

  test "returns parsed queries from provider" do
    service = ImageDescriptionService.new(image_blob: blob)
    response = FakeResponse.new(200, {
      "choices" => [
        {
          "message" => {
            "content" => "```json\n{\"queries\":[\"jordan 1\",\"nike high\"]}\n```"
          }
        }
      ]
    }, true)
    fake_client = Object.new
    fake_client.define_singleton_method(:post) do |*|
      response
    end

    with_env("IMAGE_DESCRIPTION_API_URL" => "https://vision.example") do
      result = with_stubbed_method(service, :client, fake_client) { service.call }

      assert_equal ["jordan 1", "nike high"], result
    end
  end

  test "raises error when endpoint is not configured" do
    with_env("IMAGE_DESCRIPTION_API_URL" => nil) do
      error = assert_raises(ImageDescriptionService::Error) do
        ImageDescriptionService.call(image_blob: blob)
      end

      assert_match(/is not configured/, error.message)
    end
  end

  test "raises wrapped error when response is unsuccessful" do
    service = ImageDescriptionService.new(image_blob: blob)
    response = FakeResponse.new(500, { "error" => "down" }, false)
    fake_client = Object.new
    fake_client.define_singleton_method(:post) do |*|
      response
    end

    with_env("IMAGE_DESCRIPTION_API_URL" => "https://vision.example") do
      error = assert_raises(ImageDescriptionService::Error) do
        with_stubbed_method(service, :client, fake_client) { service.call }
      end

      assert_match(/Vision model request failed: 500/, error.message)
    end
  end
end
