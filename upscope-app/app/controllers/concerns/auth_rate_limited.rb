# Per-IP rate limit on the create action of auth controllers (spec 002).
# Usage: auth_rate_limit to: 5, within: 10.minutes
module AuthRateLimited
  extend ActiveSupport::Concern

  REJECT = -> { redirect_to new_user_session_path, alert: t("auth.rate_limited"), status: :see_other }

  class_methods do
    def auth_rate_limit(to:, within:)
      rate_limit to:, within:, only: :create, store: RATE_LIMIT_STORE, with: REJECT
    end
  end
end
