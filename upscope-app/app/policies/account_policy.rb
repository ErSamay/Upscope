# Workspace settings (spec 027): owners and admins edit the name and timezone; only owners delete the workspace.
class AccountPolicy < ApplicationPolicy
  def show? = admin_or_owner? && own?
  def update? = admin_or_owner? && own?
  def destroy? = owner? && own?

  private

  def own?
    record == context.account
  end
end
