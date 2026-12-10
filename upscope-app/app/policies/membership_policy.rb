# Team members (spec 026). Everyone who can log in sees the team. Owners manage everyone; admins manage
# non-owners and never give the owner role. Owners change only their own role (stepping down to admin);
# "Make owner" adds an owner. Nobody else changes their own role.
class MembershipPolicy < ApplicationPolicy
  def index? = can_log_in?

  def update? = in_account? && (own? ? owner? : manages_record? && !record.owner?)
  def destroy? = in_account? && !own? && manages_record?
  def make_owner? = in_account? && !own? && owner? && !record.owner?
  def leave? = in_account? && own? && can_log_in?
  def switch? = own? && !record.notify_only?

  # The roles this user may set on the record, in the role select.
  def assignable_roles
    return [] unless update?
    return %w[owner admin] if own?

    %w[admin member notify_only]
  end

  private

  def own?
    record.user_id == context.user.id
  end

  def manages_record?
    owner? || (role == "admin" && !record.owner?)
  end

  def in_account?
    record.account_id == context.account&.id
  end

  class Scope < Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
