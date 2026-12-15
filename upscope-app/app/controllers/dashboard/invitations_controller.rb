module Dashboard
  # Invite people by email and revoke invitations (spec 026).
  class InvitationsController < BaseController
    def create
      authorize Invitation
      result = Accounts::InviteMembers.new(account: Current.account, inviter: Current.user,
                                           emails: params.dig(:invitation, :emails), role: params.dig(:invitation, :role)).call
      redirect_to memberships_path, status: :see_other, **flash_for(result)
    end

    def destroy
      invitation = policy_scope(Invitation).pending.find(params[:id])
      authorize invitation
      invitation.update!(revoked_at: Time.current)
      redirect_to memberships_path, notice: t(".success", email: invitation.email), status: :see_other
    end

    private

    def flash_for(result)
      return { alert: t(".errors.no_seats", count: result.seats_left) } if result.error == :no_seats
      return { alert: t(".errors.#{result.error}", max: Accounts::InviteMembers::MAX_EMAILS) } if result.error

      notice = [ (t(".success", count: result.invited.size) if result.invited.any?),
                 (t(".already_members", emails: result.already_members.join(", ")) if result.already_members.any?) ]
      { notice: notice.compact.join(" ") }
    end
  end
end
