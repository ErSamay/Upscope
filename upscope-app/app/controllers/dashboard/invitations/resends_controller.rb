module Dashboard
  module Invitations
    # Sends an invitation again with a new link (spec 026).
    class ResendsController < BaseController
      def create
        invitation = policy_scope(Invitation).pending.find(params[:invitation_id])
        authorize invitation, :resend?
        if Current.account.invitations.where(updated_at: 1.hour.ago..).count >= Accounts::InviteMembers::PER_HOUR
          return redirect_to memberships_path, alert: t("dashboard.invitations.create.errors.rate_limited"), status: :see_other
        end

        Accounts::ResendInvitation.new(invitation).call
        redirect_to memberships_path, notice: t(".success", email: invitation.email), status: :see_other
      end
    end
  end
end
