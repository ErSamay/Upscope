module Alerting
  # Sends one alert delivery (spec 007). Retries with growing waits, or after the wait the provider asked for
  # (spec 017, capped at 10 minutes). A permanent error, or the last attempt, marks the delivery failed and the
  # incident timeline says so.
  class DeliverAlertJob < ApplicationJob
    ATTEMPTS = 5
    MAX_WAIT = 10.minutes

    queue_as :alerts

    # The incident or channel was deleted meanwhile.
    discard_on ActiveRecord::RecordNotFound

    def perform(delivery_id)
      delivery = AlertDelivery.find(delivery_id)
      Alerting::Deliver.new(delivery).call
    rescue Alerting::DeliveryError => error
      if error.permanent? || executions >= ATTEMPTS
        Alerting::Deliver.mark_failed(delivery, error)
      else
        retry_job(wait: wait_for(error))
      end
    end

    private

    # Like retry_on's :polynomially_longer without jitter: 3 s, 18 s, 83 s, 258 s.
    def wait_for(error)
      return [ error.retry_in.seconds, MAX_WAIT ].min if error.retry_in

      ((executions**4) + 2).seconds
    end
  end
end
