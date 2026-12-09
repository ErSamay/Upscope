module Monitoring
  # One checker class per check type, from Monitoring::CheckTypes (spec 011).
  # Each takes a check and returns a Monitoring::Outcome.
  module Checkers
    # Raises KeyError for an unknown kind.
    def self.for(kind)
      CheckTypes.find!(kind).checker_class.constantize
    end
  end
end
