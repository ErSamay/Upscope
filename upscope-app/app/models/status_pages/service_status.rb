module StatusPages
  # A monitor's status in public words (spec 021). Returns :operational, :down, :degraded, :paused or :maintenance.
  module ServiceStatus
    MAP = {
      "up" => :operational, "pending" => :operational, "down" => :down, "verifying" => :degraded,
      "paused" => :paused, "maintenance" => :maintenance
    }.freeze

    TONES = { operational: :up, down: :down, degraded: :warn, paused: :neutral, maintenance: :info }.freeze

    def self.call(check_status) = MAP.fetch(check_status.to_s, :operational)

    def self.tone(status) = TONES.fetch(status)
  end
end
