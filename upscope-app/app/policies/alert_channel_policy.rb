# Integrations (spec 017): owners and admins manage channels; members may send a test.
# Email channels belong to members and cannot be deleted here.
class AlertChannelPolicy < ApplicationPolicy
  def index? = admin_or_owner?
  def create? = admin_or_owner? && in_account?
  def update? = admin_or_owner? && in_account?
  def destroy? = admin_or_owner? && in_account? && !(record.is_a?(AlertChannel) && record.email?)
  def test? = %w[owner admin member].include?(role) && in_account?

  private

  # Records are already loaded through Current.account. This is a second line of defense.
  def in_account?
    !record.is_a?(AlertChannel) || (context.account.present? && record.account_id == context.account.id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
