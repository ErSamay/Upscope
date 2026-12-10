# Monitor groups (spec 025): whoever manages monitors manages groups. Scope by account.
class CheckGroupPolicy < ApplicationPolicy
  def index? = editor?
  def create? = editor? && in_account?
  def update? = editor? && in_account?
  def destroy? = editor? && in_account?

  private

  def editor?
    %w[owner admin member].include?(role)
  end

  def in_account?
    !record.is_a?(CheckGroup) || (context.account.present? && record.account_id == context.account.id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
