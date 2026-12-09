module Monitoring
  # Replaces the check's row on the monitors list (spec 000 section 10). Rendered in a job.
  class BroadcastCheck
    include ActionView::RecordIdentifier

    def initialize(check)
      @check = check
    end

    def call
      Turbo::StreamsChannel.broadcast_replace_later_to(
        [ @check.account, :checks ],
        target: dom_id(@check), partial: "dashboard/checks/check", locals: { check: @check }
      )
    end
  end
end
