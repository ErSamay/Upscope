module Monitoring
  # Runs after a result is committed (spec 005). Opens and resolves incidents (spec 006)
  # and sends their alerts (spec 007). A new incident that belongs to an alert storm sends no down alert (spec 020).
  module Hooks
    def self.after_transition(transition, outcome)
      if transition.went_down?
        incident = Incidents::OpenIncident.new(transition, outcome).call
        Alerting::Dispatch.new(source: incident, event: :down).call if incident && Alerting::StormGuard.new(incident).call == :normal
      elsif transition.recovered?
        incident = Incidents::ResolveIncident.new(check_id: transition.check_id, at: transition.at, resolution: :recovered).call
        Alerting::Dispatch.new(source: incident, event: :up).call if incident
      end
    end
  end
end
