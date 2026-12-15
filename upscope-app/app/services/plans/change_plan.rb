module Plans
  # Moves a workspace to another plan (spec 031): sets plan_key and applies the plan rules in one transaction, then
  # emails the owners the monitors a downgrade paused. Run from the console now and from Stripe in spec 032.
  class ChangePlan
    def initialize(account, to:, now: Time.current)
      @account = account
      @to = Catalog.find!(to).key
      @now = now
    end

    # Returns the monitors that were paused.
    def call
      from = @account.plan_key
      return [] if from == @to

      paused = Account.transaction do
        @account.lock!
        @account.update!(plan_key: @to)
        ApplyPlanChange.new(@account, from: from, to: @to, now: @now).call
      end
      notify_owners(paused) if paused.any?
      paused
    end

    private

    def notify_owners(paused)
      ids = paused.map(&:id)
      @account.memberships.where(role: "owner").includes(:user).find_each do |membership|
        PlanMailer.with(user: membership.user, account: @account, check_ids: ids).monitors_paused.deliver_later
      end
    end
  end
end
