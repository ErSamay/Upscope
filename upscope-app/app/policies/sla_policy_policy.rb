# SLA policies (spec 029): owners and admins manage them; members can look.
class SlaPolicyPolicy < ApplicationPolicy
  def index? = viewer?
  def show? = viewer? && in_account?
  def create? = admin_or_owner? && in_account?
  def update? = admin_or_owner? && in_account?
  def destroy? = admin_or_owner? && in_account?

  private

  def viewer?
    %w[owner admin member].include?(role)
  end

  def in_account?
    !record.is_a?(SlaPolicy) || record.account_id == context.account&.id
  end

  class Scope < Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
