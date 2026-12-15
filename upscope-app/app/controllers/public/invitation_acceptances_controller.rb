module Public
  # The link in an invitation email (spec 026). GET shows the right step for the visitor; PATCH accepts.
  #   notify-only               -> "Receive alerts from X?" for anyone with the link
  #   logged in, same email     -> "Join X as Y?"
  #   logged in, other email    -> log out first
  #   user exists, logged out   -> log in, then back here
  #   no user                   -> sign up with the email fixed, no own workspace
  class InvitationAcceptancesController < ApplicationController
    layout "auth"

    rate_limit to: 20, within: 10.minutes, only: :update, store: RATE_LIMIT_STORE,
               with: -> { redirect_to request.path, alert: t("auth.rate_limited"), status: :see_other }

    before_action :set_invitation
    before_action :require_free_seat

    def show
      return render(:notify_only) if @invitation.notify_only?
      return render(signed_in_matches? ? :join : :wrong_user) if user_signed_in?

      if User.exists?(email: @invitation.email)
        store_location_for(:user, request.path)
        redirect_to new_user_session_path, notice: t(".log_in_first"), status: :see_other
      else
        session[:invitation_token] = params[:token]
        redirect_to new_user_registration_path, status: :see_other
      end
    end

    def update
      if @invitation.notify_only?
        Accounts::AcceptInvitation.new(invitation: @invitation).call
        render :alerts_accepted
      elsif user_signed_in? && signed_in_matches?
        Accounts::AcceptInvitation.new(invitation: @invitation, user: current_user).call
        session[:account_id] = @invitation.account_id
        redirect_to authenticated_root_path, notice: t(".joined", account: @invitation.account.name), status: :see_other
      else
        redirect_to invitation_acceptance_path(params[:token]), status: :see_other
      end
    end

    private

    # Spec 031: the plan may have shrunk since the invite.
    def require_free_seat
      return if Accounts::AcceptInvitation.seat_available?(@invitation)
      return if user_signed_in? && @invitation.account.memberships.exists?(user: current_user)

      render :no_seats, status: :conflict
    end

    def set_invitation
      @invitation = Invitation.find_by_token(params[:token])
      render :invalid, status: :gone unless @invitation&.usable?
    end

    def signed_in_matches?
      current_user.email.casecmp?(@invitation.email)
    end
  end
end
