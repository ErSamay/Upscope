module Reports
  # Every number of one workspace's monthly report (spec 028), with a fixed number of queries: monitors, then
  # incidents and excluded time for this month and the month before (Monitoring::BulkUptime), then the longest incident.
  # The month is the calendar month in the workspace timezone. Deleted monitors are gone with their incidents.
  class MonthlyReport
    Row = Data.define(:check, :uptime, :incidents_count, :downtime_seconds)
    Longest = Data.define(:check, :started_at, :duration_seconds)

    attr_reader :month, :range

    # month: any date in the month.
    def self.months_for(account, now: Time.current)
      zone = ActiveSupport::TimeZone[account.timezone]
      first = account.created_at.in_time_zone(zone).to_date.beginning_of_month
      last = now.in_time_zone(zone).to_date.beginning_of_month.prev_month
      first > last ? [] : (0..((last.year * 12 + last.month) - (first.year * 12 + first.month))).map { first >> it }.reverse
    end

    def initialize(account, month:, now: Time.current)
      @account = account
      @now = now
      @month = month.beginning_of_month
      @zone = ActiveSupport::TimeZone[account.timezone]
      @range = range_for(@month)
    end

    def account_name = @account.name

    def overall_uptime
      @overall_uptime ||= weighted(current_calculators, @range)
    end

    # Percentage points, 3 decimals. nil when either month has no data.
    def change
      previous = weighted(previous_calculators, range_for(@month.prev_month))
      overall_uptime && previous ? (overall_uptime - previous).round(3) : nil
    end

    def incidents_count = rows.sum(&:incidents_count)
    def downtime_seconds = rows.sum(&:downtime_seconds)

    # Lowest uptime first, then name. Monitors with no monitored time this month (paused all month) last.
    def rows
      @rows ||= checks.map { |check|
        calc = current_calculators.fetch(check.id)
        Row.new(check: check, uptime: calc.percent(@range), incidents_count: calc.incidents_count(@range),
                downtime_seconds: calc.downtime_seconds(@range))
      }.sort_by { [ it.uptime.nil? ? 1 : 0, it.uptime || 0, it.check.name.downcase ] }
    end

    def longest_incident
      @longest_incident ||= begin
        window_end = [ @range.end, @now ].min
        incidents = Incident.where(check_id: checks.map(&:id)).overlapping(@range.begin...window_end)
                            .select(:id, :check_id, :started_at, :resolved_at)
        best = incidents.max_by { clipped_duration(it, window_end) }
        best && Longest.new(check: checks.find { it.id == best.check_id }, started_at: [ best.started_at, @range.begin ].max,
                            duration_seconds: clipped_duration(best, window_end).round)
      end
    end

    def data?
      !overall_uptime.nil?
    end

    def param
      @month.strftime("%Y-%m")
    end

    private

    # Monitors that existed during the month.
    def checks
      @checks ||= @account.checks.where(created_at: ...@range.end).select(:id, :account_id, :name, :created_at).to_a
    end

    def current_calculators
      @current_calculators ||= Monitoring::BulkUptime.new(now: @now).calculators(checks, @range)
    end

    def previous_calculators
      Monitoring::BulkUptime.new(now: @now).calculators(checks, range_for(@month.prev_month))
    end

    def range_for(month)
      start = @zone.local(month.year, month.month, 1)
      start...(start + 1.month)
    end

    # Weighted by monitored seconds (spec 010), never a plain average of percents.
    def weighted(calculators, range)
      monitored = calculators.values.sum { it.monitored_seconds(range) }
      return nil unless monitored.positive?

      downtime = calculators.values.sum { it.downtime_seconds(range) }
      (monitored - downtime) / monitored.to_f * 100
    end

    def clipped_duration(incident, window_end)
      [ incident.resolved_at || @now, window_end ].min - [ incident.started_at, @range.begin ].max
    end
  end
end
