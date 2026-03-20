require "nokogiri"
require "set"
require "digest/sha1"
require "cgi"

class MarketplaceAdapters::PromUaAdapter < ApplicationService
  REQUEST_TIMEOUT = 10
  PRODUCT_URL_PATTERN = %r{https?://prom\.ua/ua/p\d+[^"'\s<]*}i
  IMAGE_URL_PATTERN = %r{https?://(?:images|st|i)\.?prom\.ua/[^"'\s<]+\.(?:jpg|jpeg|png|webp)}i

  def initialize
    @base_url = ENV.fetch("PROM_UA_BASE_URL", "https://prom.ua")
    @marketplace_name = ENV.fetch("PROM_UA_MARKETPLACE_NAME", "prom.ua")
  end

  def call(query:, limit: 30)
    return [] if query.blank?

    response = client.get("/ua/search", { search_term: query }, request_headers)
    return [] unless response.success?

    parse_items(html: response.body).first(limit)
  rescue Faraday::Error, URI::InvalidURIError => e
    Rails.logger.warn("prom_ua_scrape failed message=#{e.message}")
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

    if document.at_css('div[data-qaid="warning_panel"]')
      Rails.logger.info("prom_ua_scrape no results found")
      return []
    end

    seen_urls = Set.new
    items = []

    candidate_links(document).each do |link|
      destination_url = normalize_product_url(link["href"])
      next if destination_url.blank?
      next if seen_urls.include?(destination_url)

      container = link.ancestors("li, article, div[data-product-id]").first || link.parent
      price_node = container&.at_css('div[data-qaid="product_price"]')
      price_value = price_node ? price_node["data-qaprice"] : nil

      title = link.text.to_s.squish
      title = link["title"].to_s.squish if title.blank?

      image_node = link.ancestors("li,article,div").first&.at_css("img") || link.at_css("img")
      image_url = image_from_node(image_node)

      items << {
        marketplace_code: marketplace_name,
        marketplace_display_name: marketplace_name,
        product_title: title.presence || title_from_url(destination_url),
        thumbnail_url: normalize_image_url(image_url),
        destination_url: destination_url,
        price: price_value&.to_f,
        currency: price_node&.attr("data-qacurrency"),
        source_response_id: Digest::SHA1.hexdigest(destination_url)
      }
      seen_urls << destination_url
    end

    if items.empty?
      fallback_items = parse_items_from_raw_html(html: html, seen_urls: seen_urls)
      items.concat(fallback_items)
    end

    Rails.logger.info("prom_ua_scrape candidates=#{items.size}")

    items
  end

  def candidate_links(document)
    links = document.css("a[href]")
    links.select { |node| product_link?(node["href"]) }
  end

  def product_link?(href)
    href.to_s.match?(%r{https?://prom\.ua/ua/p\d+}i) || href.to_s.match?(%r{^/ua/p\d+}i)
  end

  def parse_items_from_raw_html(html:, seen_urls:)
    normalized_html = CGI.unescapeHTML(html.to_s).gsub("\\/", "/")

    normalized_html.to_enum(:scan, PRODUCT_URL_PATTERN).map { Regexp.last_match }.filter_map do |match|
      destination_url = normalize_product_url(match[0])
      next if destination_url.blank?
      next if seen_urls.include?(destination_url)

      context_start = [ match.begin(0) - 1000, 0 ].max
      context_end = [ match.end(0) + 400, normalized_html.length ].min
      context = normalized_html[context_start...context_end]
      image_url = context.to_s[IMAGE_URL_PATTERN]

      seen_urls << destination_url
      {
        marketplace_code: marketplace_name,
        marketplace_display_name: marketplace_name,
        product_title: title_from_url(destination_url),
        thumbnail_url: normalize_image_url(image_url),
        destination_url: destination_url,
        source_response_id: Digest::SHA1.hexdigest(destination_url)
      }
    end
  end

  def image_from_node(node)
    return nil unless node

    node["src"].presence || node["data-src"].presence || node["data-original"].presence
  end

  def title_from_url(url)
    slug = URI(url).path.to_s.split("/")[-1].to_s
    slug = slug.sub(/\.html\z/i, "")
    slug.tr("-", " ").squish.presence || "Untitled product"
  rescue URI::InvalidURIError
    "Untitled product"
  end

  def normalize_product_url(value)
    url = absolute_url(value)
    return nil if url.blank?
    return nil unless url.match?(%r{https?://prom\.ua/ua/p\d+}i)

    url.split("?").first
  end

  def normalize_image_url(value)
    url = absolute_url(value)
    return nil if url.blank?
    return nil unless url.match?(%r{https?://(?:images|st|i)\.?prom\.ua/}i)

    url
  end

  def absolute_url(value)
    return nil if value.blank?

    URI.join(base_url, value).to_s
  rescue URI::InvalidURIError
    nil
  end
end
