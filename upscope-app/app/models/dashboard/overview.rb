module Dashboard
  # Every number of the dashboard home (spec 010), with a fixed number of queries whatever the number of monitors:
  # status counts 1, down checks 2, last 24 hours 3, latest incidents 2.
  # ::Checks, because Dashboard::Checks (controllers) would be found first.
  class Overview
    DOWN_LIMIT = 10
    DOWN_STATUSES = %w[down verifying].freeze
    Last24Hours = Data.define(:uptime, :incidents_count, :affected_count, :downtime_seconds)

    def initialize(account, now: Time.current)
      @account = account
      @now = now
    end

    def status_counts
      @status_counts ||= ::Checks::StatusCountsQuery.new.call(@account)
    end

    def empty?
      status_counts.values.sum.zero?
    end

    def down_total
      status_counts.values_at(*DOWN_STATUSES).sum
    end

    # No monitor is checked: all are paused (or in maintenance).
    def no_active_checks?
      status_counts.except("paused", "maintenance").values.sum.zero?
    end

    # The longest outages first. Shows DOWN_LIMIT; down_total tells how many more there are.
    def down_checks
      @down_checks ||= @account.checks.where(status: DOWN_STATUSES).includes(:open_incident)
                               .order(:status_changed_at, :id).limit(DOWN_LIMIT).to_a
    end

    def down_more_count
      [ down_total - down_checks.size, 0 ].max
    end

    # Uptime weighted by monitored seconds, never a plain average of percents.
    def last_24_hours
      @last_24_hours ||= begin
        range = (@now - 1.day)...@now
        checks = @account.checks.select(:id, :account_id, :created_at).to_a
        calculators = Monitoring::BulkUptime.new(now: @now).calculators(checks, range).values
        monitored = calculators.sum { |calc| calc.monitored_seconds(range) }
        downtime = calculators.sum { |calc| calc.downtime_seconds(range) }
        counts = calculators.map { |calc| calc.incidents_count(range) }

        Last24Hours.new(uptime: monitored.positive? ? (monitored - downtime) / monitored.to_f * 100 : nil,
                        incidents_count: counts.sum, affected_count: counts.count(&:positive?), downtime_seconds: downtime)
      end
    end

    def latest_incidents
      @latest_incidents ||= @account.incidents.includes(:check).recent_first.limit(5).to_a
    end
  end
end
