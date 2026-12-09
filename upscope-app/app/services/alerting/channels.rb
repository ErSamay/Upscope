module Alerting
  # One channel class per alert channel kind (spec 007). Spec 017 adds more.
  module Channels
    REGISTRY = {
      "email" => "Alerting::Channels::EmailChannel"
    }.freeze

    # Raises KeyError for an unknown kind.
    def self.for(kind)
      REGISTRY.fetch(kind.to_s).constantize
    end
  end
end
