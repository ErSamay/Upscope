module Alerting
  # Builds the Alerting::Message of a delivery, or a test message (spec 017).
  # Times use the account's timezone: one chat channel serves many people.
  class MessageBuilder
    def self.test(channel)
      Message.new(event: "test", title: I18n.t("alerting.messages.test.title"), text: I18n.t("alerting.messages.test.text"),
                  severity: :info, url: Urls.integrations, fields: [])
    end

    def initialize(delivery)
      @delivery = delivery
      @account = delivery.account
    end

    def call
      Time.use_zone(@account.timezone) do
        case @delivery.event
        when "down" then down
        when "up" then up
        when "storm_started" then storm_started
        when "storm_ended" then storm_ended
        else expiry
        end
      end
    end

    private

    # A reminder (sequence > 0, spec 019) says how long it has been down.
    def down
      incident = @delivery.incident
      check = incident.check
      fields = [ *monitor_fields(check), [ t("fields.started"), time(incident.started_at) ] ]
      title = t("down.title", name: check.name)
      if @delivery.sequence.positive?
        duration = Incidents::DurationLabel.call(incident.duration_seconds)
        title = t("down.reminder_title", name: check.name, duration: duration)
        fields << [ t("fields.down_for"), duration ]
      end
      Message.new(event: "down", title: title, text: cause(incident), severity: :down, url: Urls.incident(incident), fields: fields)
    end

    def up
      incident = @delivery.incident
      check = incident.check
      duration = Incidents::DurationLabel.call(incident.duration_seconds)
      Message.new(event: "up", title: t("up.title", name: check.name), text: t("up.text", duration: duration), severity: :up,
                  url: Urls.incident(incident),
                  fields: [ *monitor_fields(check), [ t("fields.started"), time(incident.started_at) ],
                            ([ t("fields.resolved"), time(incident.resolved_at) ] if incident.resolved_at) ].compact)
    end

    def expiry
      reminder = @delivery.expiry_reminder
      check = reminder.check
      name = ExpiryWording.subject_name(reminder)
      fields = [ [ t("fields.monitor"), check.name ], [ t("fields.expires_on"), time(reminder.expires_at) ] ]
      fields << [ t("fields.issuer"), check.ssl_issuer ] if reminder.ssl? && check.ssl_issuer.present?
      Message.new(event: @delivery.event, title: t("#{reminder.kind}.title", name: name, when: ExpiryWording.when(reminder)),
                  text: I18n.t("alert_mailer.expiry.#{reminder.kind}.what_to_do"), severity: :warning,
                  url: Urls.check(check), fields: fields)
    end

    # Spec 020.
    def storm_started
      summary = StormSummary.new(@delivery.alert_storm)
      lines = summary.listed.map { |name, cause| "#{name}: #{cause}" }
      lines << t("storm_started.more", count: summary.more) if summary.more.positive?
      window = t("storm_started.minutes", count: @account.storm_window_seconds / 60)
      Message.new(event: "storm_started", title: t("storm_started.title", count: summary.total, window: window), text: lines.join("\n"),
                  severity: :down, url: Urls.storm(summary.storm), fields: [])
    end

    def storm_ended
      summary = StormSummary.new(@delivery.alert_storm)
      text = t("storm_ended.text", total: summary.total, back: summary.back_up)
      still = summary.still_down
      if still.any?
        names = still.first(StormSummary::LIST_LIMIT).map { it.check.name }.join(", ")
        names += " #{t("storm_started.more", count: still.size - StormSummary::LIST_LIMIT)}" if still.size > StormSummary::LIST_LIMIT
        text += " #{t("storm_ended.still_down", count: still.size, names: names)}"
      end
      Message.new(event: "storm_ended", title: t("storm_ended.title"), text: text, severity: :up, url: Urls.storm(summary.storm), fields: [])
    end

    def monitor_fields(check)
      [ [ t("fields.monitor"), check.name ], ([ t("fields.target"), check.display_target ] if check.target.present?) ].compact
    end

    def cause(incident)
      incident.cause_message.presence ||
        Monitoring::ErrorCodes.label(incident.cause_code, status_code: incident.status_code)
    end

    def time(value) = I18n.l(value.in_time_zone, format: :alert)

    def t(key, **) = I18n.t("alerting.messages.#{key}", **)
  end
end
