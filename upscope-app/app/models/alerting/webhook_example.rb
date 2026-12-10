module Alerting
  # Help text examples for the webhook form (spec 018). Kept in code so the payload example matches version 1.
  module WebhookExample
    PAYLOAD = JSON.pretty_generate(
      id: "evt_0000000000016", type: "monitor.down", version: 1, created_at: "2026-12-07T10:15:30Z",
      account: { id: 12, name: "Acme's workspace" },
      monitor: { id: 345, name: "example.com", type: "http", target: "https://example.com", url: "https://APP_HOST/monitors/345" },
      incident: { id: 678, started_at: "2026-12-07T10:14:50Z", resolved_at: nil, duration_seconds: 40,
                  cause: { code: "timeout", label: "Timeout", message: "No response in 30 s" }, url: "https://APP_HOST/incidents/678" }
    ).freeze

    RUBY = <<~RUBY.freeze
      timestamp = request.headers["X-Upscope-Timestamp"]
      raw_body = request.raw_post
      expected = "v1=" + OpenSSL::HMAC.hexdigest("SHA256", secret, "\#{timestamp}.\#{raw_body}")
      fresh = (Time.now.to_i - timestamp.to_i).abs < 300
      valid = fresh && Rack::Utils.secure_compare(expected, request.headers["X-Upscope-Signature"].to_s)
    RUBY

    NODE = <<~JS.freeze
      const crypto = require("crypto");
      const timestamp = req.get("X-Upscope-Timestamp");
      const expected = "v1=" + crypto.createHmac("sha256", secret).update(`${timestamp}.${rawBody}`).digest("hex");
      const given = Buffer.from(req.get("X-Upscope-Signature") || "");
      const fresh = Math.abs(Date.now() / 1000 - Number(timestamp)) < 300;
      const valid = fresh && given.length === expected.length && crypto.timingSafeEqual(given, Buffer.from(expected));
    JS
  end
end
