module Checks
  # One bar per day, oldest first (spec 008). days: [{ date:, uptime:, downtime_seconds: }] from Checks::DailyUptimeQuery.
  class UptimeBarComponent < ViewComponent::Base
    # compact: 20px bars (spec 022, compact status pages).
    def initialize(days:, compact: false)
      @days = days
      @compact = compact
    end

    def call
      tag.div(class: "flex #{@compact ? "h-5" : "h-8"} gap-0.5", role: "img", "aria-label": t("checks.uptime_bar.label", count: @days.size)) do
        safe_join(@days.map { |day| bar(day) })
      end
    end

    private

    def bar(day)
      tag.span(class: "h-full flex-1 rounded-sm #{Monitoring::UptimeFormat.bar_color(day[:uptime])}", title: title(day))
    end

    def title(day)
      date = l(day[:date], format: :short_day)
      return t("checks.uptime_bar.no_data", date: date) if day[:uptime].nil?

      percent = Monitoring::UptimeFormat.call(day[:uptime])
      return t("checks.uptime_bar.up", date: date, percent: percent) if day[:downtime_seconds].to_i.zero?

      t("checks.uptime_bar.down", date: date, percent: percent, duration: Incidents::DurationLabel.call(day[:downtime_seconds]))
    end
  end
end
