module Accounts
  # The first step of deleting a user, or a workspace when account is given (spec 027): checks the password
  # and the rules, then emails a confirmation link valid for 1 hour. Nothing is deleted here.
  class RequestDeletion
    Result = Data.define(:error)

    def initialize(user:, password:, account: nil, confirm_name: nil)
      @user = user
      @password = password.to_s
      @account = account
      @confirm_name = confirm_name.to_s.strip
    end

    def call
      error = check
      return Result.new(error: error) if error

      request = @user.deletion_requests.build(account: @account)
      raw = request.generate_token
      request.save!
      DeletionMailer.confirm(request, DeletionRequest.seal(raw)).deliver_later
      Result.new(error: nil)
    end

    # The only owner of a workspace that has other members must transfer ownership first.
    def self.blocking_accounts(user)
      owned = user.memberships.owner.select(:account_id)
      Account.where(id: owned)
             .where.not(id: Membership.owner.where(account_id: owned).where.not(user_id: user.id).select(:account_id))
             .where(id: Membership.where(account_id: owned).where.not(user_id: user.id).select(:account_id))
    end

    private

    def check
      return :password unless @user.valid_password?(@password)
      return :name if @account && @confirm_name != @account.name
      return :transfer_ownership if @account.nil? && self.class.blocking_accounts(@user).exists?

      nil
    end
  end
end
