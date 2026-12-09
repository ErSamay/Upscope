module Alerting
  # Creates one delivery per wanted channel for an event, and enqueues a job for each new row (spec 007).
  # source is an Incident (down, up) or an ExpiryReminder (ssl_expiry, domain_expiry, spec 015).
  # Safe to repeat: the unique indexes skip rows that exist, and only new rows get a job.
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

      ids = insert(channels)
      ActiveRecord.after_all_transactions_commit do
        ActiveJob.perform_all_later(ids.map { |id| Alerting::DeliverAlertJob.new(id) })
      end
      ids
    end

    private

    def insert(channels)
      now = Time.current
      rows = channels.map do |channel|
        { account_id: @source.account_id, source_column => @source.id, alert_channel_id: channel.id, event: @event,
          sequence: 0, status: "pending", attempts: 0, created_at: now, updated_at: now }
      end
      AlertDelivery.insert_all(rows, unique_by: unique_index, returning: :id).rows.flatten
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
