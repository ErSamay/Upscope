module Monitoring
  # What follows a stored result, after its transaction committed: broadcast the row when the status changed,
  # then the hooks (incidents, alerts). Shared by RunCheck and RecordHeartbeat (spec 014).
  class AfterResult
    def initialize(check, transition, outcome)
      @check = check
      @transition = transition
      @outcome = outcome
    end

    def call
      BroadcastCheck.new(@check).call if @transition.changed?
      Hooks.after_transition(@transition, @outcome)
    end
  end
end
