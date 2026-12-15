module Monitoring
  # Builds a check for the account, picks its first run time with jitter, saves it and sets its
  # alert channels (spec 007), in one transaction. Returns the check, saved or with errors.
  # alert_channel_ids nil (API or old forms) attaches the creating user's own email channel.
  # Spec 031: the account row is locked first, so two parallel creates cannot both take the last monitor slot.
  # Over the limit, the check comes back unsaved with a base error of type :plan_limit.
  class CreateCheck
    def initialize(account:, params:, user: nil, alert_channel_ids: nil, channel_rules: {})
      @account = account
      @params = params
      @user = user
      @alert_channel_ids = alert_channel_ids
      @channel_rules = channel_rules
    end

    def call
      check = @account.checks.new(@params)
      schedule(check)

      Check.transaction do
        @account.lock!
        if within_plan_limit?(check)
          Alerting::SyncCheckChannels.new(check, channel_ids, rules: @channel_rules).call if check.save
        end
      end
      check
    end

    private

    def within_plan_limit?(check)
      gate = Plans::Gate.new(@account)
      return true if gate.remaining(:monitors).positive?

      check.errors.add(:base, :plan_limit, message: I18n.t("plans.limit_reached.monitors", count: gate.limit(:monitors)))
      false
    end

    # A heartbeat waits for its first ping: NULL next_check_at is never claimed (spec 014).
    # Other checks start soon, with jitter to spread checks created together (spec 000 section 7.2).
    def schedule(check)
      if check.heartbeat?
        check.heartbeat_token = Check.generate_heartbeat_token
        check.next_check_at = nil
      else
        check.next_check_at = Time.current + rand(0..check.interval_seconds.to_i).seconds
      end
    end

    def channel_ids
      return @alert_channel_ids unless @alert_channel_ids.nil?

      membership = @user && @account.memberships.find_by(user: @user)
      membership ? [ membership.email_alert_channel&.id ].compact : []
    end
  end
end
