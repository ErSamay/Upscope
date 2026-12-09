module Incidents
  # Opens the incident for a check that went down, with its "opened" event (spec 006).
  # Safe to repeat: the unique open index turns a second call into a lookup.
  class OpenIncident
    def initialize(transition, outcome)
      @transition = transition
      @outcome = outcome
    end

    def call
      check = Check.find(@transition.check_id)
      incident = create(check)
      ActiveRecord.after_all_transactions_commit { BroadcastIncident.new(incident).call }
      incident
    rescue ActiveRecord::RecordNotUnique
      check.incidents.ongoing.sole
    end

    private

    def create(check)
      Incident.transaction do
        incident = check.incidents.create!(
          account_id: check.account_id, started_at: @transition.first_failure_at || @transition.at,
          cause_code: @outcome.error_code, cause_message: @outcome.error_message&.truncate(Incident::CAUSE_MESSAGE_LIMIT),
          status_code: @outcome.status_code, details: @outcome.details || {}
        )
        incident.events.create!(kind: :opened, occurred_at: @transition.at, data: { cause_code: @outcome.error_code })
        incident
      end
    end
  end
end
