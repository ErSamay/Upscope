module Alerting
  # Sends reminder number `sequence` of a down alert while the incident is open (spec 019).
  # Stops when the incident is over, the channel was unlinked or no longer wants down alerts, or the rule stopped
  # repeating. The unique delivery index makes a duplicate job a no-op.
  class RepeatAlertJob < ApplicationJob
    queue_as :alerts

    def perform(incident_id, channel_id, sequence)
      incident = Incident.find_by(id: incident_id)
      return if incident.nil? || incident.resolved_at

      rule = CheckAlertChannel.includes(:alert_channel).find_by(check_id: incident.check_id, alert_channel_id: channel_id)
      return if rule.nil? || rule.repeat_minutes.zero? || !rule.alert_channel.wants?(:down)

      delivery = AlertDelivery.create!(account_id: incident.account_id, incident: incident, alert_channel: rule.alert_channel,
                                       event: "down", sequence: sequence)
      deliver(delivery)
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    private

    # Inline; a retryable failure continues in DeliverAlertJob with its usual waits.
    def deliver(delivery)
      Deliver.new(delivery).call
    rescue DeliveryError => error
      error.permanent? ? Deliver.mark_failed(delivery, error) : DeliverAlertJob.set(wait: 3.seconds).perform_later(delivery.id)
    end
  end
end
