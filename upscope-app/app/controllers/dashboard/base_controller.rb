module Dashboard
  # Parent of every logged-in controller: login, Current, timezone, Pundit and layout (spec 003).
  # Load records through Current.account. Call authorize in every non-index action, policy_scope in index.
  class BaseController < ApplicationController
    include Pundit::Authorization
    include Pagy::Method

    layout "dashboard"

    before_action :authenticate_user!
    before_action :set_current_account
    around_action :use_user_time_zone

    # `if:` instead of `only: :index`: Rails raises for `only:` naming an action the controller lacks.
    after_action :verify_authorized, unless: -> { action_name == "index" }
    after_action :verify_policy_scoped, if: -> { action_name == "index" }

    rescue_from Pundit::NotAuthorizedError, with: :forbidden

    private

    def set_current_account
      Current.user = current_user
      Current.membership = current_user.memberships.includes(:account).order(:created_at).first

      if Current.membership.nil?
        sign_out(current_user)
        redirect_to new_user_session_path, alert: t("dashboard.errors.no_account"), status: :see_other
      else
        Current.account = Current.membership.account
      end
    end

    def use_user_time_zone(&)
      Time.use_zone(Current.user.timezone, &)
    end

    def pundit_user
      UserContext.new(user: Current.user, account: Current.account, membership: Current.membership)
    end

    def forbidden
      redirect_back_or_to authenticated_root_path, alert: t("dashboard.errors.forbidden"), status: :see_other
    end
  end
end
