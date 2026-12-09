module Alerting
  # Sends one alert delivery (spec 007). Retries with growing waits; after the last attempt
  # the delivery is marked failed and the incident timeline says so.
  class DeliverAlertJob < ApplicationJob
    queue_as :alerts

    retry_on Alerting::DeliveryError, wait: :polynomially_longer, attempts: 5 do |job, error|
      delivery = AlertDelivery.find_by(id: job.arguments.first)
      Alerting::Deliver.mark_failed(delivery, error) if delivery
    end

    # The incident or channel was deleted meanwhile.
    discard_on ActiveRecord::RecordNotFound

    def perform(delivery_id)
      Alerting::Deliver.new(AlertDelivery.find(delivery_id)).call
    end
  end
end
