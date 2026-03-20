class ImageUploadValidationService < ApplicationService
  MAX_SIZE_BYTES = 10.megabytes
  ALLOWED_TYPES = [ "image/jpeg", "image/png", "image/webp" ].freeze

  class ValidationError < StandardError; end

  def initialize(uploaded_file:)
    @uploaded_file = uploaded_file
  end

  def call
    raise ValidationError, "Image file is required" if uploaded_file.blank?
    raise ValidationError, "Unsupported file type. Allowed: JPEG, PNG, WEBP" unless ALLOWED_TYPES.include?(uploaded_file.content_type)
    raise ValidationError, "Image exceeds 10 MB limit" if uploaded_file.size.to_i > MAX_SIZE_BYTES

    true
  end

  private

  attr_reader :uploaded_file
end
