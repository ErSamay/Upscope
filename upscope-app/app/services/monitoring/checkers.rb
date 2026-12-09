module Monitoring
  # One checker class per check kind. Each takes a check and returns a Monitoring::Outcome.
  module Checkers
    REGISTRY = {
      "http" => "Monitoring::Checkers::HttpChecker"
    }.freeze

    # Raises KeyError for an unknown kind.
    def self.for(kind)
      REGISTRY.fetch(kind.to_s).constantize
    end
  end
end
