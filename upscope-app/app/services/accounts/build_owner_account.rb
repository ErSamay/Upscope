module Accounts
  # Builds (does not save) a new account and an owner membership on a new user.
  # Saving the user then saves all three rows in one transaction.
  class BuildOwnerAccount
    SUFFIX = "'s workspace".freeze
    FALLBACK_NAME = "My workspace".freeze
    NAME_LIMIT = 100

    def initialize(user)
      @user = user
    end

    def call
      account = Account.new(name: account_name, timezone: @user.timezone)
      @user.memberships.build(account: account, role: :owner)
      account
    end

    private

    def account_name
      return FALLBACK_NAME if @user.name.blank?

      "#{@user.name.strip.first(NAME_LIMIT - SUFFIX.length)}#{SUFFIX}"
    end
  end
end
