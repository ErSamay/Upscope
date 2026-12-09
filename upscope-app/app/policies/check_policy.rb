# Monitors: owners, admins and members manage them. Notify-only users cannot log in at all.
class CheckPolicy < ApplicationPolicy
  def index? = can_manage?
  def show? = can_manage? && in_account?
  def create? = can_manage? && in_account?
  def update? = can_manage? && in_account?
  def destroy? = can_manage? && in_account?
  def pause? = can_manage? && in_account?
  def resume? = can_manage? && in_account?

  private

  def can_manage?
    %w[owner admin member].include?(role)
  end

  # Records are already loaded through Current.account. This is a second line of defense.
  def in_account?
    !record.is_a?(Check) || (context.account.present? && record.account_id == context.account.id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
