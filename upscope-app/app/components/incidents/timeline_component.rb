module Incidents
  # An incident's timeline events, newest first. Each kind has its own `<kind>_line` method returning
  # [icon, icon class, text], so later specs add kinds without touching the others.
  class TimelineComponent < ViewComponent::Base
    Line = Data.define(:icon, :icon_class, :text, :at)

    def initialize(incident:)
      @incident = incident
      @events = incident.events.sort_by { |event| [ event.occurred_at, event.id ] }.reverse
    end

    def lines
      @events.map do |event|
        icon, icon_class, text = public_send("#{event.kind}_line", event.data)
        Line.new(icon:, icon_class:, text:, at: event.occurred_at)
      end
    end

    def opened_line(data)
      [ "x-circle", "text-down", t("incidents.events.opened", cause: cause_label(data["cause_code"])) ]
    end

    def resolved_line(data)
      [ "check-circle", "text-up", t("incidents.events.resolved", duration: DurationLabel.call(data["duration_seconds"])) ]
    end

    def alert_sent_line(data)
      [ "envelope", "text-fg-muted",
        t("incidents.events.alert_sent", address: data["channel_name"], event: t("alerting.events.#{data["event"]}")) ]
    end

    def alert_failed_line(data)
      [ "exclamation-triangle", "text-warn",
        t("incidents.events.alert_failed", address: data["channel_name"], error: data["error"]) ]
    end

    private

    def cause_label(code)
      return code.to_s unless Monitoring::ErrorCodes::ALL.include?(code)

      Monitoring::ErrorCodes.label(code, status_code: @incident.status_code)
    end
  end
end
