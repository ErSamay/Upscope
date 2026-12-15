module Accounts
  # Invites up to 20 emails with one role (spec 026). Skips people who are already members, refreshes an open
  # invitation to the same email (new token and expiry, so the old link stops working) and emails each person.
  class InviteMembers
    MAX_EMAILS = 20
    PER_HOUR = 50
    Result = Data.define(:invited, :already_members, :error, :seats_left) do
      def initialize(invited:, already_members:, error:, seats_left: nil) = super
    end

    def initialize(account:, inviter:, emails:, role:)
      @account = account
      @inviter = inviter
      @emails = self.class.parse(emails)
      @role = role.to_s
    end

    def self.parse(text)
      text.to_s.split(/[\s,;]+/).map { it.strip.downcase }.compact_blank.uniq
    end

    def call
      error = check_input
      return Result.new(invited: [], already_members: [], error: error) if error

      members = @account.users.where(email: @emails).pluck(:email)
      to_invite = @emails - members
      return Result.new(invited: [], already_members: members, error: :rate_limited) if over_hourly_limit?(to_invite.size)

      # Spec 031: the whole request is refused when the seats do not fit; no partial invites.
      # A refreshed open invitation already holds its seat.
      seats_left = seats_left()
      if seats_needed(to_invite) > seats_left
        return Result.new(invited: [], already_members: members, error: :no_seats, seats_left: seats_left)
      end

      to_invite.each { |email| invite(email) }
      Result.new(invited: to_invite, already_members: members, error: nil)
    end

    private

    def check_input
      return :blank if @emails.empty?
      return :too_many if @emails.size > MAX_EMAILS
      return :role unless Invitation::ROLES.include?(@role)

      :invalid_email if @emails.any? { !URI::MailTo::EMAIL_REGEXP.match?(it) || it.length > Invitation::EMAIL_MAX }
    end

    def seat_limit = @role == "notify_only" ? :notify_seats : :login_seats

    # A fresh gate: counts must be current, not memoized on the account.
    def seats_left
      Plans::Gate.new(@account).remaining(seat_limit)
    end

    def seats_needed(emails)
      already_invited = @account.invitations.open.where(email: emails, role: same_seat_roles).count
      emails.size - already_invited
    end

    def same_seat_roles
      @role == "notify_only" ? %w[notify_only] : Plans::Usage::LOGIN_ROLES
    end

    def over_hourly_limit?(count)
      @account.invitations.where(updated_at: 1.hour.ago..).count + count > PER_HOUR
    end

    def invite(email)
      invitation = @account.invitations.pending.find_or_initialize_by(email: email)
      invitation.assign_attributes(role: @role, invited_by: @inviter)
      raw = invitation.generate_token
      invitation.save!
      InvitationMailer.invite(invitation, Invitation.seal(raw)).deliver_later
    end
  end
end
