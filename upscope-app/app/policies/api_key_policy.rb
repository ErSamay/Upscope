# API keys (spec 030): owners and admins create and revoke them.
class ApiKeyPolicy < ApplicationPolicy
  def index? = admin_or_owner?
  def create? = admin_or_owner? && in_account?
  def destroy? = admin_or_owner? && in_account?

  private

  def in_account?
    !record.is_a?(ApiKey) || (context.account.present? && record.account_id == context.account.id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
