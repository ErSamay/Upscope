module Alerting
  # Creates one delivery per wanted channel for an incident event, and enqueues a job for each new row
  # (spec 007). Safe to repeat: the unique index skips rows that exist, and only new rows get a job.
  class Dispatch
    EVENTS = %w[down up].freeze

    def initialize(incident, event)
      raise ArgumentError, "Unknown alert event: #{event}" unless EVENTS.include?(event.to_s)

      @incident = incident
      @event = event.to_s
    end

    def call
      channels = @incident.check.alert_channels.select { |channel| channel.wants?(@event) }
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
        { account_id: @incident.account_id, incident_id: @incident.id, alert_channel_id: channel.id, event: @event,
          sequence: 0, status: "pending", attempts: 0, created_at: now, updated_at: now }
      end
      AlertDelivery.insert_all(rows, unique_by: :index_alert_deliveries_uniqueness, returning: :id).rows.flatten
    end
  end
end
