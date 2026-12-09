# Incidents: owners, admins and members see them (spec 006). The system opens and resolves them.
class IncidentPolicy < ApplicationPolicy
  def index? = can_view?
  def show? = can_view? && in_account?

  private

  def can_view?
    %w[owner admin member].include?(role)
  end

  # Records are already loaded through Current.account. This is a second line of defense.
  def in_account?
    !record.is_a?(Incident) || (context.account.present? && record.account_id == context.account.id)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(account: context.account)
    end
  end
end
