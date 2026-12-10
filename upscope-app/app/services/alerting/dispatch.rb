module Alerting
  # Creates one delivery per wanted channel for an event, and enqueues a job for each new row (spec 007).
  # source is an Incident (down, up) or an ExpiryReminder (ssl_expiry, domain_expiry, spec 015).
  # Safe to repeat: the unique indexes skip rows that exist, and only new rows get a job.
  # A down alert waits for the channel's delay on this monitor (spec 019): due delay minutes after the incident opened.
  class Dispatch
    EVENTS = %w[down up ssl_expiry domain_expiry].freeze

    def initialize(source:, event:)
      raise ArgumentError, "Unknown alert event: #{event}" unless EVENTS.include?(event.to_s)

      @source = source
      @event = event.to_s
    end

    def call
      channels = @source.check.alert_channels.select { |channel| channel.wants?(@event) }
      return [] if channels.empty?

      due = due_times(channels)
      rows = insert(channels, due)
      delayed = rows.select { |_, channel_id| due[channel_id] }
      record_delays(delayed, channels, due)
      ActiveRecord.after_all_transactions_commit { enqueue(rows, due) }
      rows.map(&:first)
    end

    private

    # { channel_id => deliver_after } for delayed down alerts only.
    def due_times(channels)
      return {} unless incident? && @event == "down"

      delays = CheckAlertChannel.where(check_id: @source.check_id, alert_channel_id: channels.map(&:id)).where("delay_minutes > 0")
                                .pluck(:alert_channel_id, :delay_minutes)
      delays.to_h { |channel_id, minutes| [ channel_id, @source.created_at + minutes.minutes ] }
    end

    # Returns [[delivery_id, channel_id], ...] for the new rows.
    def insert(channels, due)
      now = Time.current
      rows = channels.map do |channel|
        { account_id: @source.account_id, source_column => @source.id, alert_channel_id: channel.id, event: @event,
          sequence: 0, status: "pending", attempts: 0, deliver_after: due[channel.id], created_at: now, updated_at: now }
      end
      AlertDelivery.insert_all(rows, unique_by: unique_index, returning: %i[id alert_channel_id]).rows
    end

    def record_delays(delayed, channels, due)
      by_id = channels.index_by(&:id)
      delayed.each do |_, channel_id|
        channel = by_id.fetch(channel_id)
        sender = Channels.for(channel.kind).new(channel: channel)
        @source.events.create!(kind: :alert_delayed, occurred_at: Time.current,
                               data: { channel_name: sender.recipient_label, channel_kind: channel.kind, event: @event,
                                       deliver_after: due[channel_id].utc.iso8601,
                                       delay_minutes: ((due[channel_id] - @source.created_at) / 60).round })
      end
    end

    def enqueue(rows, due)
      now_jobs = rows.reject { |_, channel_id| due[channel_id] }.map { |id, _| DeliverAlertJob.new(id) }
      ActiveJob.perform_all_later(now_jobs)
      rows.each do |id, channel_id|
        DeliverAlertJob.set(wait_until: due[channel_id]).perform_later(id) if due[channel_id]
      end
    end

    def incident?
      @source.is_a?(Incident)
    end

    def source_column
      incident? ? :incident_id : :expiry_reminder_id
    end

    def unique_index
      incident? ? :index_alert_deliveries_uniqueness : :index_alert_deliveries_reminder_uniqueness
    end
  end
end
