# The API reference page (spec 030) is documentation: every login role may read it.
class ApiReferencePolicy < ApplicationPolicy
  def show? = %w[owner admin member].include?(role)
end
