require "test_helper"

class ImageSearchRequestTest < ActiveSupport::TestCase
  def valid_attributes
    {
      submitted_at: Time.current,
      upload_filename: "sample.jpg",
      upload_content_type: "image/jpeg",
      upload_size_bytes: 1024,
      status: :received
    }
  end

  test "is valid with allowed content type and size" do
    record = ImageSearchRequest.new(valid_attributes)

    assert record.valid?
  end

  test "is invalid when upload size is greater than 10MB" do
    record = ImageSearchRequest.new(valid_attributes.merge(upload_size_bytes: 10.megabytes + 1))

    assert_not record.valid?
    assert_includes record.errors[:upload_size_bytes], "must be less than or equal to 10485760"
  end

  test "is invalid with unsupported content type" do
    record = ImageSearchRequest.new(valid_attributes.merge(upload_content_type: "application/pdf"))

    assert_not record.valid?
    assert_includes record.errors[:upload_content_type], "is not included in the list"
  end
end
