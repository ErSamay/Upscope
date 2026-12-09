module Dashboard
  # "Down right now" card (spec 010). checks come with their open incident preloaded.
  class DownNowComponent < ViewComponent::Base
    def initialize(checks:, more_count:, no_active_checks:, now: Time.current)
      @checks = checks
      @more_count = more_count
      @no_active_checks = no_active_checks
      @now = now
    end

    private

    attr_reader :checks, :more_count

    def empty_text
      @no_active_checks ? t("dashboard.down_now.no_active") : t("dashboard.down_now.all_up")
    end

    def duration(check)
      return nil if check.status_changed_at.nil?

      t("dashboard.down_now.for", duration: Incidents::DurationLabel.call(@now - check.status_changed_at))
    end

    def cause(check)
      incident = check.open_incident
      return t("ui.status.verifying") if incident.nil?

      Monitoring::ErrorCodes.label(incident.cause_code, status_code: incident.status_code)
    end
  end
end
