module Monitoring
  # Builds a check for the account, picks its first run time with jitter, saves it and sets its
  # alert channels (spec 007), in one transaction. Returns the check, saved or with errors.
  # alert_channel_ids nil (API or old forms) attaches the creating user's own email channel.
  class CreateCheck
    def initialize(account:, params:, user: nil, alert_channel_ids: nil)
      @account = account
      @params = params
      @user = user
      @alert_channel_ids = alert_channel_ids
    end

    def call
      check = @account.checks.new(@params)
      # Jitter spreads checks created together (spec 000 section 7.2). Uses the interval just assigned.
      check.next_check_at = Time.current + rand(0..check.interval_seconds.to_i).seconds

      Check.transaction do
        Alerting::SyncCheckChannels.new(check, channel_ids).call if check.save
      end
      check
    end

    private

    def channel_ids
      return @alert_channel_ids unless @alert_channel_ids.nil?

      membership = @user && @account.memberships.find_by(user: @user)
      membership ? [ membership.email_alert_channel&.id ].compact : []
    end
  end
end
