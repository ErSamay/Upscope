# Maintenance windows (spec 024): owners, admins and members manage them, like monitors. Scope by account.
class MaintenanceWindowPolicy < ApplicationPolicy
  def index? = editor?
  def create? = editor? && in_account?
  def update? = editor? && in_account?
  def destroy? = editor? && in_account?

  private

  def editor?
    %w[owner admin member].include?(role)
  end

  def in_account?
    !record.is_a?(MaintenanceWindow) || (context.account.present? && record.account_id == context.account.id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
