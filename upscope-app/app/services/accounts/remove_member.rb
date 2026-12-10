module Accounts
  # Removes a membership and keeps the user (spec 026). The database deletes the member's email alert channel.
  # Used for "Remove" and "Leave workspace". Returns false with errors on the membership for the last owner.
  class RemoveMember
    def initialize(membership)
      @membership = membership
    end

    def call
      @membership.account.with_lock { @membership.destroy }
      @membership.destroyed?
    end
  end
end
