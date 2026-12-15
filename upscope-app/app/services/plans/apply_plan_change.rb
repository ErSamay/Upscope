module Plans
  # Makes a workspace fit its new plan (spec 031). Never deletes rows: it pauses, raises intervals and switches off.
  # Going up only clears what an earlier downgrade did. Returns the monitors it paused, for the owners' email.
  class ApplyPlanChange
    def initialize(account, from:, to:, now: Time.current)
      @account = account
      @from = Catalog.find!(from)
      @to = Catalog.find!(to)
      @gate = Gate.new(account)
      @now = now
    end

    def call
      paused = pause_monitors_over_limit
      raise_short_intervals
      @to.feature?(:webhooks) ? enable_plan_webhooks : disable_webhooks
      resume_plan_limit_pauses
      paused
    end

    private

    # The newest monitors over the limit. The limit counts every monitor, paused or not.
    def pause_monitors_over_limit
      over = @account.checks.count - @to.limit(:monitors)
      return [] unless over.positive?

      candidates = @account.checks.where.not(status: "paused").order(created_at: :desc, id: :desc).limit(over).to_a
      candidates.select { Monitoring::PauseCheck.new(it, now: @now, reason: "plan_limit").call }
    end

    def raise_short_intervals
      minimum = @to.limit(:min_interval_seconds)
      @account.checks.where(interval_seconds: ...minimum).find_each do |check|
        check.interval_seconds = minimum
        check.reschedule_for_new_interval
        check.update_columns(interval_seconds: minimum, next_check_at: check.next_check_at, updated_at: @now)
      end
    end

    def disable_webhooks
      @account.alert_channels.where(kind: "webhook", disabled_at: nil).find_each { it.disable!(AlertChannel::PLAN_DISABLED_REASON) }
    end

    def enable_plan_webhooks
      @account.alert_channels.where(kind: "webhook", disabled_reason: AlertChannel::PLAN_DISABLED_REASON).find_each(&:enable!)
    end

    # Oldest first, while there is room among the monitors that run.
    def resume_plan_limit_pauses
      running = @account.checks.where.not(status: "paused").count
      room = @to.limit(:monitors) - running
      return unless room.positive?

      @account.checks.paused.where(id: CheckPause.open.plan_limit.select(:check_id))
              .order(:created_at, :id).limit(room).each { Monitoring::ResumeCheck.new(it, now: @now, enforce_limit: false).call }
    end
  end
end
