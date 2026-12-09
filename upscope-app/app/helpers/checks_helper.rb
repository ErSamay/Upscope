# Small helpers for the monitors list (spec 009).
module ChecksHelper
  # The list passes uptimes for the whole page (Monitoring::BulkUptime). A broadcast renders one row
  # without them, so that row computes its own (one check, cheap).
  def check_row_uptime(check, uptimes)
    return uptimes[check.id] if uptimes&.key?(check.id)

    Monitoring::UptimeCalculator.new(check).percent((Time.current - 1.day)...Time.current)
  end

  def check_response_time(check)
    return "-" if check.last_response_time_ms.nil?

    Charts::Scale.new([ 1 ]).label(check.last_response_time_ms)
  end
end
