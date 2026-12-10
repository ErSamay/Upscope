module Alerting
  # The sender class of a channel kind, from Alerting::ChannelTypes (spec 017).
  module Channels
    # Raises KeyError for an unknown kind.
    def self.for(kind)
      ChannelTypes.find!(kind).sender_class.constantize
    end
  end
end
