module Accounts
  # Deletes a user after the email confirmation (spec 027), in this order:
  #   1. workspaces where the user is the only member: Accounts::DestroyAccountJob
  #   2. memberships (their email channels go with them in the database), then the user
  # Returns false when the user became the only owner of a shared workspace since the request.
  class DestroyUser
    def initialize(user)
      @user = user
    end

    def call
      return false if RequestDeletion.blocking_accounts(@user).exists?

      solo = Account.where(id: @user.memberships.select(:account_id))
                    .where.not(id: Membership.where.not(user_id: @user.id).select(:account_id)).pluck(:id)
      User.transaction { @user.destroy! }
      solo.each { DestroyAccountJob.perform_later(it) }
      true
    end
  end
end
