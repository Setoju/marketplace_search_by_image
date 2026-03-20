require "test_helper"

class ImageUploadValidationServiceTest < ActiveSupport::TestCase
  FakeUpload = Struct.new(:content_type, :size)

  test "returns true for valid upload" do
    upload = FakeUpload.new("image/jpeg", 10_000)

    assert ImageUploadValidationService.call(uploaded_file: upload)
  end

  test "raises validation error when file is missing" do
    error = assert_raises(ImageUploadValidationService::ValidationError) do
      ImageUploadValidationService.call(uploaded_file: nil)
    end

    assert_match(/Image file is required/, error.message)
  end

  test "raises validation error when content type is unsupported" do
    upload = FakeUpload.new("application/pdf", 10_000)

    error = assert_raises(ImageUploadValidationService::ValidationError) do
      ImageUploadValidationService.call(uploaded_file: upload)
    end

    assert_match(/Unsupported file type/, error.message)
  end

  test "raises validation error when image is too large" do
    upload = FakeUpload.new("image/png", 10.megabytes + 1)

    error = assert_raises(ImageUploadValidationService::ValidationError) do
      ImageUploadValidationService.call(uploaded_file: upload)
    end

    assert_match(/Image exceeds 10 MB limit/, error.message)
  end
end
