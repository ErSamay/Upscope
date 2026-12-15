module Plans
  # What a workspace uses against its plan limits (spec 031), in 4 queries. Open invitations take a seat,
  # so revoking one frees it.
  class Usage
    LOGIN_ROLES = %w[owner admin member].freeze

    def initialize(account)
      @account = account
    end

    def monitors = @monitors ||= @account.checks.count
    def status_pages = @status_pages ||= @account.status_pages.count
    def login_seats = seats.fetch(:login)
    def notify_seats = seats.fetch(:notify)

    def for(limit)
      public_send(limit)
    end

    private

    def seats
      @seats ||= begin
        members = @account.memberships.group(:role).count
        invites = @account.invitations.open.group(:role).count
        counts = members.merge(invites) { |_, a, b| a + b }
        { login: LOGIN_ROLES.sum { counts.fetch(it, 0) }, notify: counts.fetch("notify_only", 0) }
      end
    end
  end
end
