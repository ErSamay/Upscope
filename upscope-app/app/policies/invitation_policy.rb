# Invitations (spec 026): owners and admins invite, resend and revoke. The owner role is never invited.
class InvitationPolicy < ApplicationPolicy
  def index? = admin_or_owner?
  def create? = admin_or_owner? && in_account?
  def destroy? = admin_or_owner? && in_account?
  def resend? = admin_or_owner? && in_account?

  private

  def in_account?
    !record.is_a?(Invitation) || record.account_id == context.account&.id
  end

  class Scope < Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
