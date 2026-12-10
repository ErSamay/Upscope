module Accounts
  # Turns an invitation into a membership with its email alert channel (specs 026 and 007), in one transaction.
  # Notify-only: creates a confirmed user with a random password when none exists; that user cannot log in.
  # A user who is already a member keeps their role; the invitation is used up either way.
  class AcceptInvitation
    def initialize(invitation:, user: nil)
      @invitation = invitation
      @user = user
    end

    # Returns the membership, or nil when the invitation is no longer usable.
    def call
      Invitation.transaction do
        @invitation.lock!
        return nil unless @invitation.usable?

        user = @user || find_or_create_notify_only_user
        membership = @invitation.account.memberships.find_by(user: user) || create_membership(user)
        @invitation.update!(accepted_at: Time.current)
        membership
      end
    end

    private

    def create_membership(user)
      membership = @invitation.account.memberships.build(user: user, role: @invitation.role)
      membership.build_email_alert_channel(account: @invitation.account, kind: :email, name: user.email)
      membership.save!
      membership
    end

    def find_or_create_notify_only_user
      User.find_by(email: @invitation.email) || User.create!(
        email: @invitation.email,
        name: @invitation.email.split("@").first.first(100),
        password: SecureRandom.base58(40),
        timezone: @invitation.account.timezone,
        confirmed_at: Time.current
      )
    end
  end
end
