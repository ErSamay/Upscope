module Checks
  # Uptime per local day for the 30 day bar (spec 008). Days come from Time.zone, so a daylight saving
  # day is 23 or 25 hours. Today counts until now. One incident query through one UptimeCalculator.
  class DailyUptimeQuery
    def call(check, days: 30, now: Time.current, calculator: nil)
      calculator ||= Monitoring::UptimeCalculator.new(check, now: now)
      today = now.in_time_zone.to_date
      dates = ((today - (days - 1))..today).to_a
      ranges = dates.map { |date| date.in_time_zone.beginning_of_day...(date + 1).in_time_zone.beginning_of_day }

      dates.zip(ranges, calculator.percents(ranges)).map do |date, range, uptime|
        { date: date, uptime: uptime, downtime_seconds: uptime ? calculator.downtime_seconds(range) : 0 }
      end
    end
  end
end
