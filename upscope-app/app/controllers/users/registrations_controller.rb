module Users
  # Sign up only (new and create). Creates a user, an account and an owner membership together.
  # Through an invitation link (spec 026): the email comes from the invitation, no own workspace is created,
  # the user is confirmed (the link proved the email) and joins the inviting workspace in the same transaction.
  class RegistrationsController < Devise::RegistrationsController
    include AuthRateLimited

    layout "auth"
    auth_rate_limit to: 5, within: 10.minutes

    before_action :configure_sign_up_params, only: :create
    helper_method :pending_invitation

    def create
      return super unless pending_invitation
      # Spec 031: the invitation page explains that the workspace has no free seat.
      unless Accounts::AcceptInvitation.seat_available?(pending_invitation)
        return redirect_to(invitation_acceptance_path(session[:invitation_token]), status: :see_other)
      end

      User.transaction do
        super do |user|
          next unless user.persisted?

          Accounts::AcceptInvitation.new(invitation: pending_invitation, user: user).call
          session[:account_id] = pending_invitation.account_id
          session.delete(:invitation_token)
        end
      end
    end

    protected

    def build_resource(hash = {})
      super
      resource.timezone = TimezoneValidator::FALLBACK unless TimezoneValidator.valid?(resource.timezone)
      if pending_invitation
        resource.email = pending_invitation.email
        resource.skip_confirmation!
      else
        Accounts::BuildOwnerAccount.new(resource).call
      end
    end

    def after_inactive_sign_up_path_for(_resource)
      new_user_session_path
    end

    private

    # The invitation from the link this visitor opened (session[:invitation_token]), while it is still usable
    # and the email has no user yet. Notify-only invitations never sign up.
    def pending_invitation
      return @pending_invitation if defined?(@pending_invitation)

      invitation = Invitation.find_by_token(session[:invitation_token])
      @pending_invitation = invitation if invitation&.usable? && !invitation.notify_only? && !User.exists?(email: invitation.email)
    end

    def configure_sign_up_params
      devise_parameter_sanitizer.permit(:sign_up, keys: %i[name timezone])
    end
  end
end
