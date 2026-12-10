# Number formats shared by the report page and email (spec 028).
module ReportsHelper
  def report_uptime(percent)
    Monitoring::UptimeFormat.call(percent)
  end

  # "+0.020 points", "-1.500 points", or nil when there is nothing to compare with.
  def report_change(points)
    return nil if points.nil?

    t("reports.change", value: format("%+.3f", points))
  end

  def report_duration(seconds)
    seconds.to_i.zero? ? t("reports.none") : Incidents::DurationLabel.call(seconds)
  end
end
