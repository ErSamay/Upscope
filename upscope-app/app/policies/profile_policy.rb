# The user's own settings: profile, email, password, 2FA, deleting their user (spec 027). Anyone who can log in.
class ProfilePolicy < ApplicationPolicy
  def show? = can_log_in?
  def update? = can_log_in?
end
