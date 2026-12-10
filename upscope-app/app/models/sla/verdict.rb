module Sla
  # Thresholds to verdict (spec 029). ORDER goes from best to worst, for the worse-verdict emails.
  module Verdict
    ORDER = %w[no_data met at_risk breached].freeze

    module_function

    def call(lowest:, target:, warning:)
      return "no_data" if lowest.nil?
      return "met" if lowest >= warning
      return "at_risk" if lowest >= target

      "breached"
    end

    def worse?(new_verdict, old_verdict)
      ORDER.index(new_verdict) > ORDER.index(old_verdict || "no_data")
    end
  end
end
