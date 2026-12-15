# The Plan settings page (spec 031): owners and admins. Members see the sidebar badge only.
class PlanPolicy < ApplicationPolicy
  def show? = admin_or_owner?
end
