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
    # Spec 031: an action that does not fit the plan goes back with the plan's message.
    rescue_from Plans::LimitReached, with: :plan_limit_reached

    private

    # The workspace in session[:account_id] when the user can log in there, else their oldest such
    # membership (spec 026). Re-checked on every request, so a removed member moves on at once.
    def set_current_account
      Current.user = current_user
      Current.membership = current_membership

      if Current.membership.nil?
        session.delete(:account_id)
        sign_out(current_user)
        redirect_to new_user_session_path, alert: t("dashboard.errors.no_account"), status: :see_other
      else
        Current.account = Current.membership.account
        session[:account_id] = Current.account.id
      end
    end

    def current_membership
      logins = current_user.memberships.includes(:account).where.not(role: :notify_only)
      (session[:account_id] && logins.find_by(account_id: session[:account_id])) || logins.order(:created_at, :id).first
    end

    def use_user_time_zone(&)
      Time.use_zone(Current.user.timezone, &)
    end

    def pundit_user
      UserContext.new(user: Current.user, account: Current.account, membership: Current.membership)
    end

    def plan_limit_reached(error)
      redirect_back_or_to authenticated_root_path, alert: error.message, status: :see_other
    end

    def forbidden
      redirect_back_or_to authenticated_root_path, alert: t("dashboard.errors.forbidden"), status: :see_other
    end
  end
end
