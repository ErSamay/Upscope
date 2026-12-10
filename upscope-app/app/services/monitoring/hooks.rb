module Monitoring
  # Runs after a result is committed (spec 005). Opens and resolves incidents (spec 006)
  # and sends their alerts (spec 007). A new incident that belongs to an alert storm sends no down alert (spec 020).
  # Status page subscribers are notified too (spec 023).
  module Hooks
    def self.after_transition(transition, outcome)
      if transition.went_down?
        incident = Incidents::OpenIncident.new(transition, outcome).call
        return unless incident

        Alerting::Dispatch.new(source: incident, event: :down).call if Alerting::StormGuard.new(incident).call == :normal
        # Status page subscribers hear about it even during a storm, grouped per page (spec 023).
        StatusPages::ScheduleSubscriberNotifications.new(incident, :down).call
      elsif transition.recovered?
        incident = Incidents::ResolveIncident.new(check_id: transition.check_id, at: transition.at, resolution: :recovered).call
        return unless incident

        Alerting::Dispatch.new(source: incident, event: :up).call
        StatusPages::ScheduleSubscriberNotifications.new(incident, :up).call
      end
    end
  end
end
