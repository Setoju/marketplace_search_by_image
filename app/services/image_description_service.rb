class ImageDescriptionService < ApplicationService
  class Error < StandardError; end
  
  DESCRIPTION_TIMEOUT = 60

  def initialize(image_blob:, upload_filename: nil)
    @image_blob = image_blob
  end

  def call
    description = provider_description
    raise Error, "Vision model returned no description" if description.blank?
    
    JSON.parse(description)["queries"]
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
              text: build_prompt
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
      content.strip.sub(/\A```(?:json)?\s*/i, "").sub(/\s*```\z/i, "").squish
    when Array
      content.filter_map { |entry| entry.is_a?(Hash) ? entry["text"] : nil }.join(" ").squish
    else
      nil
    end
  end

  def build_prompt
    <<~PROMPT
      You are an e-commerce search query generator.

      Your task is to analyze the product in the image and generate multiple diverse search queries that could be used to find similar items on online marketplaces.

      Instructions:
      - Identify product type, brand, model, color, and key attributes if visible
      - Generate 5 different search queries
      - Queries should vary in specificity (some detailed, some generic)
      - Include variations with and without brand/model
      - Include natural phrasing used in marketplaces
      - Queries should be up to 4 words long
      - Include color in some queries but only one color per query
      - Avoid full sentences

      Output format (JSON only):
      {
        "queries": [
          "query 1",
          "query 2",
          "query 3",
          "query 4",
          "query 5"
        ]
      }
    PROMPT
  end
end
