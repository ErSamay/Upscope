# Monitors must never reach private networks in production (spec 005, SSRF).
if Rails.env.production? && ENV["ALLOW_PRIVATE_TARGETS"] == "true"
  raise "ALLOW_PRIVATE_TARGETS=true is not allowed in production"
end
