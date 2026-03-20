require "nokogiri"
require "set"
require "digest/sha1"
require "cgi"

class MarketplaceAdapters::OlxUaAdapter < ApplicationService
  REQUEST_TIMEOUT = 10

  def initialize
    @base_url = ENV.fetch("OLX_UA_BASE_URL", "https://www.olx.ua/uk/")
    @marketplace_name = ENV.fetch("OLX_UA_MARKETPLACE_NAME", "olx.ua")
  end

  def call(query:, limit: 10)
    return [] if query.blank?

    response = client.get("/uk/list/q-#{CGI.escape(query)}/", nil, request_headers)
    return [] unless response.success?

    parse_items(html: response.body).first(limit)
  rescue Faraday::Error, URI::InvalidURIError => e
    Rails.logger.warn("olx_ua_scrape failed message=#{e.message}")
    []
  end

  private

  attr_reader :base_url, :marketplace_name

  def client
    @client ||= Faraday.new(url: base_url) do |f|
      f.options.open_timeout = REQUEST_TIMEOUT
      f.options.timeout = REQUEST_TIMEOUT
      f.adapter Faraday.default_adapter
    end
  end

  def request_headers
    {
      "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36",
      "Accept" => "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
      "Accept-Language" => "uk-UA,uk;q=0.9,en-US;q=0.8,en;q=0.7"
    }
  end

  def parse_items(html:)
    document = Nokogiri::HTML(html)

    span = document.at_css('span[data-testid="total-count"]')
    if span && span.text.strip.include?("0")
      Rails.logger.info("olx_ua_scrape no results found")
      return []
    end

    items = []

    document.css('div[data-cy="l-card"]').first(10).each do |card|
      link_node = card.at_css("a[href]")
      next unless link_node

      destination_url = absolute_url(link_node["href"])
      next if destination_url.blank?

      title_node = card.at_css('div[data-testid="ad-card-title"] h4')
      title = title_node ? title_node.text.squish : "Untitled product"

      price_node = card.at_css('p[data-testid="ad-price"]')
      price_text = price_node ? price_node.text.squish : nil
      price = price_text ? price_text.gsub(/[^\d.]/, "").to_f : nil
      currency = price_text&.include?("грн") ? "UAH" : nil

      img_node = card.at_css("img")
      image_url = img_node ? img_node["src"] : nil

      items << {
        marketplace_code: marketplace_name,
        marketplace_display_name: marketplace_name,
        product_title: title,
        thumbnail_url: image_url,
        destination_url: destination_url,
        price: price,
        currency: currency,
        source_response_id: Digest::SHA1.hexdigest(destination_url)
      }
    end
    Rails.logger.info("olx_ua_scrape candidates=#{items.size}")
    items
  end

  def absolute_url(value)
    return nil if value.blank?

    URI.join(base_url, value).to_s
  rescue URI::InvalidURIError
    nil
  end
end
