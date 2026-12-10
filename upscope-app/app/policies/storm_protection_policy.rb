# Alert storm protection settings (spec 020): the record is the account. Only owners and admins change them.
class StormProtectionPolicy < ApplicationPolicy
  def show? = admin_or_owner? && own_account?
  def update? = admin_or_owner? && own_account?

  private

  def own_account?
    context.account.present? && record == context.account
  end
end
