module Monitoring
  # A status move made by ApplyResult. first_failure_at is the value before a pass cleared it,
  # so spec 006 can use it as the incident start.
  Transition = Data.define(:check_id, :from, :to, :at, :first_failure_at) do
    def changed?
      from != to
    end

    def went_down?
      changed? && to == "down"
    end

    def recovered?
      changed? && from == "down" && to == "up"
    end
  end
end
