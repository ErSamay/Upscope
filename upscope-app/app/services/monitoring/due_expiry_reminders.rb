module Monitoring
  # Which expiry thresholds to record and which one to send (spec 015). Pure.
  # A monitor added 10 days before expiry gets one reminder (14), not 30 and 14 at once:
  # thresholds other than the smallest crossed one are recorded as not dispatched.
  module DueExpiryReminders
    Result = Data.define(:record, :dispatch)

    module_function

    # days_left: whole days until expiry, floored. already: thresholds recorded for this expiry date.
    def call(days_left:, already:)
      return Result.new(record: [], dispatch: nil) if days_left.negative?

      crossed = ExpiryReminder::THRESHOLDS.select { days_left <= it }
      smallest = crossed.min
      Result.new(record: crossed - already, dispatch: (smallest unless smallest.nil? || already.include?(smallest)))
    end
  end
end
