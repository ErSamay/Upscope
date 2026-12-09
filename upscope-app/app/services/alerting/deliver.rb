module Alerting
  # Sends one delivery through its channel, updates the row and writes the timeline event (spec 007).
  # Only incident deliveries have a timeline; expiry reminders (spec 015) do not.
  # A DeliveryError is saved on the row and raised again, so the job retries.
  class Deliver
    def self.mark_failed(delivery, error)
      delivery.update!(status: :failed, error_message: error.message.truncate(AlertDelivery::ERROR_MESSAGE_LIMIT))
      return if delivery.incident.nil?

      channel = Channels.for(delivery.alert_channel.kind).new(delivery)
      delivery.incident.events.create!(kind: :alert_failed, occurred_at: Time.current,
                                       data: { channel_name: channel.recipient_label, event: delivery.event,
                                               error: delivery.error_message })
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
                                            data: { channel_name: channel.recipient_label, event: @delivery.event })
      end
      Incidents::BroadcastIncident.new(@delivery.incident).call if @delivery.incident
    end
  end
end
