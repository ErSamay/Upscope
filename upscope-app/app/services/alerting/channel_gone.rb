module Alerting
  # The provider says the webhook or chat no longer exists (spec 017). Alerting::Deliver marks the delivery
  # failed and disables the channel with this message as the reason. Never retried.
  class ChannelGone < StandardError
  end
end
