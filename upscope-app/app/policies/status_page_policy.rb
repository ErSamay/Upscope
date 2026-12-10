# Status pages (spec 021): owners, admins and members manage them. Scope by account.
class StatusPagePolicy < ApplicationPolicy
  def index? = editor?
  def create? = editor? && in_account?
  def update? = editor? && in_account?
  def destroy? = editor? && in_account?
  # The monitor picker's search.
  def search? = editor?

  private

  def editor?
    %w[owner admin member].include?(role)
  end

  # Records are already loaded through Current.account. This is a second line of defense.
  def in_account?
    !record.is_a?(StatusPage) || (context.account.present? && record.account_id == context.account.id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
