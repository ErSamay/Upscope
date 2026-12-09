module Accounts
  # Builds (does not save) a new account, an owner membership and the owner's email alert channel
  # on a new user (specs 002 and 007). Saving the user then saves all rows in one transaction.
  class BuildOwnerAccount
    SUFFIX = "'s workspace".freeze
    FALLBACK_NAME = "My workspace".freeze
    NAME_LIMIT = 100

    def initialize(user)
      @user = user
    end

    def call
      account = Account.new(name: account_name, timezone: @user.timezone)
      membership = @user.memberships.build(account: account, role: :owner)
      # Built through the membership, so autosave saves it after the account and the membership exist
      membership.build_email_alert_channel(account: account, kind: :email, name: @user.email)
      account
    end

    private

    def account_name
      return FALLBACK_NAME if @user.name.blank?

      "#{@user.name.strip.first(NAME_LIMIT - SUFFIX.length)}#{SUFFIX}"
    end
  end
end
