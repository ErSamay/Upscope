# Monthly reports (spec 028): anyone who can log in, for the current workspace only.
class ReportPolicy < ApplicationPolicy
  def index? = can_log_in?
  def show? = can_log_in?
end
