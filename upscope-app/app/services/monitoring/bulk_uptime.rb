module Monitoring
  # Uptime over one range for many checks with two queries: incidents and pauses (spec 009).
  # Returns { check_id => calculator }, so callers can read percent and downtime.
  class BulkUptime
    def initialize(now: Time.current)
      @now = now
    end

    # { check_id => percent or nil }
    def call(checks, range)
      calculators(checks, range).transform_values { |calculator| calculator.percent(range) }
    end

    def calculators(checks, range)
      ids = checks.map(&:id)
      window = range.begin...[ range.end, @now ].min
      incidents = Incident.where(check_id: ids).overlapping(window).group_by(&:check_id)
      pauses = CheckPause.where(check_id: ids).overlapping(window).group_by(&:check_id)

      checks.to_h do |check|
        [ check.id, UptimeCalculator.new(check, now: @now, incidents: incidents.fetch(check.id, []),
                                                pauses: pauses.fetch(check.id, [])) ]
      end
    end
  end
end
