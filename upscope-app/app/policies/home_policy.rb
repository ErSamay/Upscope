# The dashboard home. Any member who can log in may see it.
class HomePolicy < ApplicationPolicy
  def show?
    can_log_in?
  end
end
