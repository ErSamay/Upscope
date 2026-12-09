# Heartbeat checks (spec 014): extra time after the expected interval before the monitor goes down.
class Check::Settings::Heartbeat < Check::Settings::Base
  GRACE_PERIODS = [ 60, 300, 600, 900, 1800, 3600 ].freeze

  attribute :grace_seconds, :integer, default: 300

  validates :grace_seconds, inclusion: { in: GRACE_PERIODS }
end
