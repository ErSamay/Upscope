module Monitoring
  # Runs after a result is committed (spec 005). Opens and resolves incidents (spec 006)
  # and sends their alerts (spec 007).
  module Hooks
    def self.after_transition(transition, outcome)
      if transition.went_down?
        incident = Incidents::OpenIncident.new(transition, outcome).call
        Alerting::Dispatch.new(source: incident, event: :down).call if incident
      elsif transition.recovered?
        incident = Incidents::ResolveIncident.new(check_id: transition.check_id, at: transition.at, resolution: :recovered).call
        Alerting::Dispatch.new(source: incident, event: :up).call if incident
      end
    end
  end
end
