module Alerting
  # A channel could not deliver (spec 007). Channels wrap their network and provider errors in it.
  # Alerting::DeliverAlertJob retries it, after retry_in seconds when the provider said so (spec 017),
  # and not at all when permanent (a 4xx that will not change on retry).
  class DeliveryError < StandardError
    attr_reader :retry_in

    def initialize(message = nil, retry_in: nil, permanent: false)
      super(message)
      @retry_in = retry_in
      @permanent = permanent
    end

    def permanent? = @permanent
  end
end
