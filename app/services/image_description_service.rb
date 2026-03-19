class ImageDescriptionService < ApplicationService
  class Error < StandardError; end
  
  DESCRIPTION_TIMEOUT = 60

  def initialize(image_blob:, upload_filename: nil)
    @image_blob = image_blob
  end

  def call
    description = provider_description
    raise Error, "Vision model returned no description" if description.blank?
    
    description.split.first(12).join(" ")
  end

  private

  attr_reader :image_blob

  def provider_description
    url = ENV["IMAGE_DESCRIPTION_API_URL"]

    raise Error, "IMAGE_DESCRIPTION_API_URL is not configured" if url.blank?

    response = client.post("/v1/chat/completions", payload, headers)
    unless response.success?
      raise Error, "Vision model request failed: #{response.status} - #{response.body}"
    end

    content = response.body.dig("choices", 0, "message", "content")
    normalize_content(content)
  rescue Faraday::Error => e
    raise Error, "Vision model provider unavailable: #{e.message}"
  end

  def client
    @client ||= Faraday.new(url: ENV.fetch("IMAGE_DESCRIPTION_API_URL")) do |f| 
      f.request :json
      f.response :json, parser_options: { symbolize_names: false }, content_type: /\bjson$/
      f.options.open_timeout = DESCRIPTION_TIMEOUT
      f.options.timeout = DESCRIPTION_TIMEOUT
      f.adapter Faraday.default_adapter
    end
  end

  def headers
    h = { "Content-Type" => "application/json" }
    if ENV["IMAGE_DESCRIPTION_API_KEY"].present?
      h["Authorization"] = "Bearer #{ENV["IMAGE_DESCRIPTION_API_KEY"]}"
    end
    h
  end

  def payload
    {
      model: ENV.fetch("IMAGE_DESCRIPTION_MODEL", "gpt-4o-mini"),
      messages: [
        {
          role: "user",
          content: [
            {
              type: "text",
              text: "You are an assistant that extracts the primary product name for an e-commerce search query from an image. Output only the short, concise product name (1-3 words) that would be used to scrape a marketplace. Identify the specific brand and model if visible. Examples: If the image is black air jordan sneakers, output 'jordan sneakers'. If the image is a flathead screwdriver on a table, output 'flathead screwdriver'. Do not include colors, backgrounds, or full sentences. Respond ONLY with the search query text."
            },
            {
              type: "image_url",
              image_url: {
                url: "data:#{image_blob.content_type};base64,#{Base64.strict_encode64(image_blob.download)}"
              }
            }
          ]
        }
      ]
    }
  end

  def normalize_content(content)
    case content
    when String
      content.squish
    when Array
      content.filter_map { |entry| entry.is_a?(Hash) ? entry["text"] : nil }.join(" ").squish
    else
      nil
    end
  end
end
