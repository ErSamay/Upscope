module Checks
  # Daily uptime for many checks (spec 021): one incidents query and one pauses query in total,
  # then Checks::DailyUptimeQuery per check with the preloaded calculator.
  # Returns { check_id => { days: [{ date:, uptime:, downtime_seconds: }], percent: Float or nil } }.
  # percent is over the whole period, weighted by monitored time (not an average of daily percents).
  class BulkDailyUptimeQuery
    def call(checks, days: 90, now: Time.current)
      today = now.in_time_zone.to_date
      range = (today - (days - 1)).in_time_zone.beginning_of_day...(today + 1).in_time_zone.beginning_of_day
      calculators = Monitoring::BulkUptime.new(now: now).calculators(checks, range)

      checks.to_h do |check|
        calculator = calculators.fetch(check.id)
        [ check.id, { days: DailyUptimeQuery.new.call(check, days: days, now: now, calculator: calculator),
                      percent: calculator.percent(range) } ]
      end
    end
  end
end
