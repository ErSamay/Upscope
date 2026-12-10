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
      if data["sequence"].to_i.positive?
        return [ "envelope", "text-fg-muted", t("incidents.events.reminder_sent", number: data["sequence"], address: data["channel_name"]) ]
      end

      [ "envelope", "text-fg-muted",
        t("incidents.events.alert_sent", kind: kind_label(data), address: data["channel_name"],
                                         event: t("alerting.events.#{data["event"]}")) ]
    end

    # Spec 019.
    def alert_delayed_line(data)
      time = I18n.l(Time.zone.parse(data["deliver_after"].to_s), format: :alert)
      [ "pause", "text-fg-muted", t("incidents.events.alert_delayed", address: data["channel_name"], time: time, minutes: data["delay_minutes"]) ]
    end

    # Spec 020.
    def alert_suppressed_line(data)
      [ "pause", "text-fg-muted", t("incidents.events.alert_suppressed", address: data["channel_name"]) ]
    end

    def alert_cancelled_line(data)
      [ "x-circle", "text-fg-muted", t("incidents.events.alert_cancelled", address: data["channel_name"]) ]
    end

    def alert_failed_line(data)
      [ "exclamation-triangle", "text-warn",
        t("incidents.events.alert_failed", kind: kind_label(data), address: data["channel_name"], error: data["error"]) ]
    end

    private

    # Events before spec 017 have no channel_kind: they were all email.
    def kind_label(data)
      type = Alerting::ChannelTypes.find(data["channel_kind"] || "email")
      type ? t(type.label_key) : data["channel_kind"].to_s
    end

    def cause_label(code)
      return code.to_s unless Monitoring::ErrorCodes::ALL.include?(code)

      Monitoring::ErrorCodes.label(code, status_code: @incident.status_code)
    end
  end
end
