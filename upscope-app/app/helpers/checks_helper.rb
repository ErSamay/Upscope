# Small helpers for the monitors list (spec 009).
module ChecksHelper
  # The list passes uptimes for the whole page (Monitoring::BulkUptime). A broadcast renders one row
  # without them, so that row computes its own (one check, cheap).
  def check_row_uptime(check, uptimes)
    return uptimes[check.id] if uptimes&.key?(check.id)

    Monitoring::UptimeCalculator.new(check).percent((Time.current - 1.day)...Time.current)
  end

  # "GET, 2 headers, codes 200-399, follow redirects" (spec 016).
  def advanced_http_summary(check)
    settings = check.typed_settings
    parts = [ settings.http_method ]
    count = check.typed_secrets&.headers&.size.to_i
    parts << t("dashboard.checks.advanced_http.summary.headers", count: count) if count.positive?
    parts << t("dashboard.checks.advanced_http.summary.basic_auth") if check.typed_secrets&.basic_auth
    parts << t("dashboard.checks.advanced_http.summary.codes", codes: settings.up_status_codes)
    parts << t("dashboard.checks.advanced_http.summary.#{settings.follow_redirects ? 'follow' : 'no_follow'}")
    parts << t("dashboard.checks.advanced_http.summary.slow", ms: settings.slow_threshold_ms) if settings.slow_threshold_ms
    parts.join(", ")
  end

  # Delay and repeat labels of the channel rule modal (spec 019).
  def channel_delay_label(minutes)
    minutes.zero? ? t("dashboard.checks.channel_rule.immediately") : t("dashboard.checks.channel_rule.after", duration: rule_duration(minutes))
  end

  def channel_repeat_label(minutes)
    minutes.zero? ? t("dashboard.checks.channel_rule.never") : t("dashboard.checks.channel_rule.every", duration: rule_duration(minutes))
  end

  def channel_repeat_summary(minutes)
    minutes.zero? ? t("dashboard.checks.channel_rule.no_repeat") : t("dashboard.checks.channel_rule.repeat_every", duration: rule_duration(minutes))
  end

  # "Immediately, no repeat" or "After 5 min, repeat every 30 min".
  def channel_rule_summary(delay, repeat)
    "#{channel_delay_label(delay)}, #{channel_repeat_summary(repeat)}"
  end

  def rule_duration(minutes)
    return t("dashboard.checks.channel_rule.minutes", count: minutes) if minutes < 60

    t("dashboard.checks.channel_rule.hours", count: minutes / 60)
  end

  def check_response_time(check)
    return "-" if check.last_response_time_ms.nil?

    Charts::Scale.new([ 1 ]).label(check.last_response_time_ms)
  end
end
