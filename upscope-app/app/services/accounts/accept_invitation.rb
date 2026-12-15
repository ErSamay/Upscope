module Accounts
  # Turns an invitation into a membership with its email alert channel (specs 026 and 007), in one transaction.
  # Notify-only: creates a confirmed user with a random password when none exists; that user cannot log in.
  # A user who is already a member keeps their role; the invitation is used up either way.
  class AcceptInvitation
    def initialize(invitation:, user: nil)
      @invitation = invitation
      @user = user
    end

    # The plan's seats (spec 031). The open invitation itself already counts, so it fits unless the plan shrank
    # since the invite.
    def self.seat_available?(invitation)
      limit = invitation.notify_only? ? :notify_seats : :login_seats
      gate = Plans::Gate.new(invitation.account)
      gate.usage.for(limit) <= gate.limit(limit)
    end

    # Returns the membership, or nil when the invitation is no longer usable.
    # Raises Plans::LimitReached when the workspace has no free seat.
    def call
      Invitation.transaction do
        @invitation.lock!
        return nil unless @invitation.usable?
        raise Plans::LimitReached.new(:seats, I18n.t("plans.limit_reached.no_free_seat")) unless already_member? || self.class.seat_available?(@invitation)

        user = @user || find_or_create_notify_only_user
        membership = @invitation.account.memberships.find_by(user: user) || create_membership(user)
        @invitation.update!(accepted_at: Time.current)
        membership
      end
    end

    private

    def already_member?
      @user && @invitation.account.memberships.exists?(user: @user)
    end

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
