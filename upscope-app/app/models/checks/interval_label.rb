module Checks
  # Human text for check intervals and timeouts.
  #   Checks::IntervalLabel.call(300)     # => "Every 5 min"
  #   Checks::IntervalLabel.duration(300) # => "5 minutes"
  class IntervalLabel
    def self.call(seconds)
      translate("checks.interval_label", seconds)
    end

    def self.duration(seconds)
      translate("checks.durations", seconds)
    end

    def self.translate(scope, seconds)
      seconds = seconds.to_i
      unit, count =
        if seconds >= 3600 && (seconds % 3600).zero?
          [ :hours, seconds / 3600 ]
        elsif seconds >= 60 && (seconds % 60).zero?
          [ :minutes, seconds / 60 ]
        else
          [ :seconds, seconds ]
        end
      I18n.t("#{scope}.#{unit}", count: count)
    end
    private_class_method :translate
  end
end
