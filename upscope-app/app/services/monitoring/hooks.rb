module Monitoring
  # Runs after a result is committed. Spec 006 opens and resolves incidents here.
  module Hooks
    def self.after_transition(_transition, _outcome)
    end
  end
end
