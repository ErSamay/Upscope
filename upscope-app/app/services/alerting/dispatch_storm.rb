module Alerting
  # Creates one delivery per channel for a storm event (spec 020) and enqueues them.
  # storm_started: every channel linked to a monitor of the storm that wants down alerts, once per channel.
  # storm_ended: the channels that got storm_started. Safe to repeat: the unique index skips existing rows.
  class DispatchStorm
    def initialize(storm, event)
      @storm = storm
      @event = event.to_s
    end

    def call
      channels = @event == "storm_started" ? started_channels : ended_channels
      return [] if channels.empty?

      now = Time.current
      rows = channels.map do |channel|
        { account_id: @storm.account_id, alert_storm_id: @storm.id, alert_channel_id: channel.id, event: @event,
          sequence: 0, status: "pending", attempts: 0, created_at: now, updated_at: now }
      end
      ids = AlertDelivery.insert_all(rows, unique_by: :index_alert_deliveries_storm_uniqueness, returning: :id).rows.flatten
      ActiveRecord.after_all_transactions_commit { ActiveJob.perform_all_later(ids.map { DeliverAlertJob.new(it) }) }
      ids
    end

    private

    def started_channels
      AlertChannel.where(account_id: @storm.account_id)
                  .where(id: CheckAlertChannel.where(check_id: @storm.incidents.select(:check_id)).select(:alert_channel_id))
                  .select { it.wants?(@event) }
    end

    def ended_channels
      AlertChannel.where(id: @storm.alert_deliveries.event_storm_started.where(status: %w[sent pending]).select(:alert_channel_id))
    end
  end
end
