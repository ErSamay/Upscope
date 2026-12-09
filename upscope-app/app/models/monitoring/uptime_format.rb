require "bigdecimal"

module Monitoring
  # Uptime percent as text and color (spec 008). 3 decimals, floored, so 99.9996 never shows as 100.000%.
  module UptimeFormat
    GOOD = 99.9
    FAIR = 99.0
    TEXT_COLORS = { good: "text-up", fair: "text-warn", bad: "text-down", none: "text-fg-muted" }.freeze
    BAR_COLORS = { good: "bg-up", fair: "bg-warn", bad: "bg-down", none: "bg-idle/40" }.freeze

    module_function

    def call(value)
      return I18n.t("monitoring.uptime.no_data") if value.nil?
      return "100%" if value == 100

      "#{format('%.3f', BigDecimal(value.to_s).floor(3))}%"
    end

    def text_color(value)
      TEXT_COLORS.fetch(grade(value))
    end

    def bar_color(value)
      BAR_COLORS.fetch(grade(value))
    end

    def grade(value)
      return :none if value.nil?
      return :good if value >= GOOD
      return :fair if value >= FAIR

      :bad
    end
  end
end
