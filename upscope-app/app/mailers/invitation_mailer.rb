# The invitation email (spec 026). The token arrives sealed (Invitation.seal), so the job queue never holds it in clear.
class InvitationMailer < ApplicationMailer
  def invite(invitation, sealed_token)
    @invitation = invitation
    @account = invitation.account
    @inviter = invitation.invited_by&.name || t(".someone")
    @role = t("team.roles.#{invitation.role}.name")
    @accept_url = invitation_acceptance_url(Invitation.unseal(sealed_token))
    mail(to: invitation.email, subject: t(".subject", inviter: @inviter, account: @account.name))
  end
end
