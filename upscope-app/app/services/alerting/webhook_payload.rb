module Alerting
  # Version 1 webhook payload (spec 018), one method per type. New fields may be added within version 1;
  # nothing is removed or renamed without a new version. Times are UTC ISO 8601.
  class WebhookPayload
    VERSION = 1
    ID_WIDTH = 13
    # Crockford base32: no I, L, O or U.
    ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ".freeze
    TYPES = { "down" => "monitor.down", "up" => "monitor.up", "ssl_expiry" => "ssl.expiring", "domain_expiry" => "domain.expiring",
              "storm_started" => "storm.started", "storm_ended" => "storm.ended" }.freeze

    # "evt_" + the delivery id in fixed-width base32: the same for every retry of that delivery.
    def self.event_id(delivery_id)
      digits = []
      value = delivery_id
      until value.zero?
        value, rest = value.divmod(32)
        digits.unshift(ALPHABET[rest])
      end
      "evt_#{digits.join.rjust(ID_WIDTH, '0')}"
    end

    def self.test(channel, now: Time.current)
      { id: "evt_test_#{SecureRandom.alphanumeric(16)}", type: "test", version: VERSION, created_at: iso(now),
        account: account(channel.account), monitor: nil }
    end

    def self.iso(time) = time&.utc&.iso8601

    def self.account(account) = { id: account.id, name: account.name }

    def initialize(delivery)
      @delivery = delivery
    end

    def call
      base = { id: self.class.event_id(@delivery.id), type: TYPES.fetch(@delivery.event), version: VERSION,
               created_at: iso(@delivery.created_at), account: self.class.account(@delivery.account) }
      return base.merge(incident_part) if @delivery.incident
      return base.merge(storm_part) if @delivery.alert_storm

      base.merge(expiry_part)
    end

    private

    def incident_part
      incident = @delivery.incident
      # reminder (spec 019): 0 for the first down alert, n for reminder n. Additive within version 1.
      part = @delivery.event_down? ? { reminder: @delivery.sequence } : {}
      part.merge(monitor: monitor(incident.check), incident: incident_object(incident))
    end

    def incident_object(incident)
      { id: incident.id, started_at: iso(incident.started_at), resolved_at: iso(incident.resolved_at),
        duration_seconds: incident.duration_seconds(now: @delivery.created_at),
        cause: { code: incident.cause_code, label: Monitoring::ErrorCodes.label(incident.cause_code, status_code: incident.status_code),
                 message: incident.cause_message },
        url: Urls.incident(incident) }
    end

    # Spec 020. monitor is null, like the test event: a storm has many.
    def storm_part
      storm = @delivery.alert_storm
      summary = StormSummary.new(storm)
      { monitor: nil,
        storm: { id: storm.id, started_at: iso(storm.started_at), ended_at: iso(storm.ended_at), incidents_count: summary.total,
                 monitors: summary.monitors, url: Urls.storm(storm) } }
    end

    def expiry_part
      reminder = @delivery.expiry_reminder
      check = reminder.check
      expiry = { kind: reminder.kind, expires_at: iso(reminder.expires_at),
                 days_left: ((reminder.expires_at - @delivery.created_at) / 1.day).floor }
      reminder.ssl? ? expiry[:issuer] = check.ssl_issuer : expiry[:domain] = check.domain_name
      { monitor: monitor(check), expiry: expiry }
    end

    def monitor(check)
      { id: check.id, name: check.name, type: check.kind, target: check.target, url: Urls.check(check) }
    end

    def iso(time) = self.class.iso(time)
  end
end
