class Rack::Attack
  throttle("image-search/ip", limit: 30, period: 1.hour) do |req|
    req.ip if req.post? && req.path == "/api/v1/image-searches"
  end

  self.throttled_response = lambda do |env|
    now = Time.now.utc
    match_data = env["rack.attack.match_data"] || {}
    period = match_data[:period] || 3600
    retry_after = (period - (now.to_i % period)).to_i

    body = {
      error: "rate_limited",
      message: "Rate limit exceeded. Please retry later.",
      retry_after_seconds: retry_after
    }.to_json

    [ 429, { "Content-Type" => "application/json", "Retry-After" => retry_after.to_s }, [ body ] ]
  end
end

Rails.application.config.middleware.use Rack::Attack
