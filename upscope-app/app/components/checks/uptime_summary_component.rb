module Checks
  # Uptime boxes on the monitor page (spec 008). periods: [{ label:, percent:, incidents: }], values computed
  # by Monitoring::UptimeCalculator in the controller.
  class UptimeSummaryComponent < ViewComponent::Base
    def initialize(periods:)
      @periods = periods
    end

    def call
      tag.div(class: "grid grid-cols-2 gap-4 lg:grid-cols-4") do
        safe_join(@periods.map { |period| box(period) })
      end
    end

    private

    def box(period)
      tag.div(class: "rounded-xl border border-line bg-surface p-4") do
        safe_join([
          tag.p(period[:label], class: "text-xs font-medium uppercase tracking-wide text-fg-muted"),
          tag.p(Monitoring::UptimeFormat.call(period[:percent]),
                class: "mt-1 text-2xl font-semibold #{Monitoring::UptimeFormat.text_color(period[:percent])}"),
          (tag.p(t("checks.uptime.incidents", count: period[:incidents]), class: "mt-1 text-xs text-fg-muted") unless period[:percent].nil?)
        ].compact)
      end
    end
  end
end
