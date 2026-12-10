module Accounts
  # Changes a member's role (spec 026). Who may set which role is MembershipPolicy's job; the last owner rule
  # lives in Membership. The account row is locked, so two owners cannot step down at the same time.
  class ChangeRole
    def initialize(membership:, role:)
      @membership = membership
      @role = role.to_s
    end

    def call
      @membership.account.with_lock { @membership.update(role: @role) }
    end
  end
end
