module Alerting
  # Sends one delivery through its channel, updates the row and writes the timeline event (spec 007).
  # Only incident deliveries have a timeline; expiry reminders (spec 015) do not.
  # A DeliveryError is saved on the row and raised again, so the job retries.
  # ChannelGone (spec 017) fails the delivery, disables the channel and is not raised: there is nothing to retry.
  # Spec 019: a down alert for a resolved incident is cancelled; an up alert needs a sent first down alert on the same
  # channel; a sent down alert schedules the next reminder when the monitor's rule repeats.
  # Spec 020: alerts of an incident in an active alert storm are skipped as suppressed. Down reminders keep their
  # schedule, so they resume after the storm. Storm incidents get their up alert without a sent down alert.
  class Deliver
    MAX_REPEATS = 48

    def self.mark_failed(delivery, error)
      delivery.update!(status: :failed, error_message: error.message.truncate(AlertDelivery::ERROR_MESSAGE_LIMIT))
      return if delivery.incident.nil?

      channel = Channels.for(delivery.alert_channel.kind).new(delivery)
      delivery.incident.events.create!(kind: :alert_failed, occurred_at: Time.current,
                                       data: { channel_name: channel.recipient_label, channel_kind: delivery.alert_channel.kind,
                                               event: delivery.event, error: delivery.error_message })
      Incidents::BroadcastIncident.new(delivery.incident).call
    end

    def initialize(delivery)
      @delivery = delivery
    end

    def call
      channel = claim
      return if channel.nil?

      channel.deliver!
      finish(channel)
    rescue ChannelGone => error
      @delivery.alert_channel.disable!(error.message)
      self.class.mark_failed(@delivery, error)
    rescue DeliveryError => error
      @delivery.update!(error_message: error.message.truncate(AlertDelivery::ERROR_MESSAGE_LIMIT))
      raise
    end

    private

    # Locks the row, skips it if needed and counts the attempt. Returns the channel to send with, or nil.
    def claim
      AlertDelivery.transaction do
        @delivery.lock!
        next nil unless @delivery.pending?

        next nil if stop_for_incident

        channel = Channels.for(@delivery.alert_channel.kind).new(@delivery)
        if (reason = channel.skip_reason)
          @delivery.update!(status: :skipped, error_message: reason.truncate(AlertDelivery::ERROR_MESSAGE_LIMIT))
          next nil
        end

        @delivery.increment!(:attempts)
        channel
      end
    end

    def finish(channel)
      AlertDelivery.transaction do
        @delivery.update!(status: :sent, sent_at: Time.current, error_message: nil)
        @delivery.incident&.events&.create!(kind: :alert_sent, occurred_at: @delivery.sent_at,
                                            data: { channel_name: channel.recipient_label, channel_kind: @delivery.alert_channel.kind,
                                                    event: @delivery.event, sequence: @delivery.sequence })
      end
      Incidents::BroadcastIncident.new(@delivery.incident).call if @delivery.incident
      schedule_repeat
    end

    # True when the incident rules of spec 019 stop this delivery; the row is updated here.
    def stop_for_incident
      incident = @delivery.incident
      return false if incident.nil?

      if @delivery.event_down? && incident.resolved_at
        cancel(incident)
        true
      elsif incident.alert_storm&.active?
        suppress(incident)
        true
      elsif @delivery.event_up? && incident.alert_storm_id.nil? && !down_sent?
        @delivery.update!(status: :skipped, error_message: I18n.t("alerting.skip.no_down_sent"))
        true
      else
        false
      end
    end

    # Only the first alert writes "cancelled". Reminders just stop.
    def cancel(incident)
      @delivery.update!(status: :cancelled)
      return unless @delivery.sequence.zero?

      sender = Channels.for(@delivery.alert_channel.kind).new(@delivery)
      incident.events.create!(kind: :alert_cancelled, occurred_at: Time.current,
                              data: { channel_name: sender.recipient_label, channel_kind: @delivery.alert_channel.kind })
    end

    def suppress(incident)
      @delivery.update!(status: :skipped, error_message: I18n.t("alerting.skip.storm"))
      sender = Channels.for(@delivery.alert_channel.kind).new(@delivery)
      incident.events.create!(kind: :alert_suppressed, occurred_at: Time.current,
                              data: { channel_name: sender.recipient_label, channel_kind: @delivery.alert_channel.kind,
                                      event: @delivery.event })
      schedule_repeat
    end

    def down_sent?
      AlertDelivery.sent.exists?(incident_id: @delivery.incident_id, alert_channel_id: @delivery.alert_channel_id,
                                 event: "down", sequence: 0)
    end

    def schedule_repeat
      return unless @delivery.event_down? && @delivery.incident && @delivery.sequence < MAX_REPEATS

      rule = CheckAlertChannel.find_by(check_id: @delivery.incident.check_id, alert_channel_id: @delivery.alert_channel_id)
      return if rule.nil? || rule.repeat_minutes.zero?

      RepeatAlertJob.set(wait: rule.repeat_minutes.minutes)
                    .perform_later(@delivery.incident_id, @delivery.alert_channel_id, @delivery.sequence + 1)
    end
  end
end
