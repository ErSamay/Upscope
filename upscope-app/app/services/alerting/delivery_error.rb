module Alerting
  # A channel could not deliver, for a reason worth retrying (spec 007). Channels wrap their
  # network and provider errors in it. Alerting::DeliverAlertJob retries on it.
  class DeliveryError < StandardError
  end
end
