module Accounts
  # New token and expiry for a pending invitation, and the email again (spec 026). The old link stops working.
  class ResendInvitation
    def initialize(invitation)
      @invitation = invitation
    end

    def call
      raw = @invitation.generate_token
      @invitation.save!
      InvitationMailer.invite(@invitation, Invitation.seal(raw)).deliver_later
    end
  end
end
