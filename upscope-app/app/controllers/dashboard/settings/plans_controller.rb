module Dashboard
  module Settings
    # Usage against the plan and the plan comparison (spec 031).
    class PlansController < BaseController
      def show
        authorize :plan
        @gate = Current.account.plan_gate
        @support_email = ENV.fetch("SUPPORT_EMAIL", "support@upscope.example")
      end
    end
  end
end
