module Sla
  # One policy over one period (spec 029): uptime and budget per monitor, the lowest uptime, and the verdict.
  # The verdict follows the lowest monitor uptime. Three queries whatever the number of monitors.
  class Evaluation
    Row = Data.define(:check, :uptime, :budget, :verdict)

    attr_reader :policy, :period

    def initialize(policy, period:, now: Time.current)
      @policy = policy
      @period = period
      @now = now
    end

    def rows
      @rows ||= begin
        checks = @policy.checks.select(:id, :account_id, :name, :created_at).order(:name).to_a
        calculators = Monitoring::BulkUptime.new(now: @now).calculators(checks, @period)
        checks.map { |check| row(check, calculators.fetch(check.id)) }.sort_by { [ it.uptime.nil? ? 1 : 0, it.uptime || 0 ] }
      end
    end

    def lowest_uptime
      rows.filter_map(&:uptime).min
    end

    def verdict
      Verdict.call(lowest: lowest_uptime, target: @policy.target_percent, warning: @policy.warning_percent)
    end

    # The monitor with the lowest uptime, for the budget bar on the card.
    def worst
      rows.first if rows.first&.uptime
    end

    def troubled_count
      rows.count { %w[at_risk breached].include?(it.verdict) }
    end

    def just_started?
      @now - @period.begin < 1.day
    end

    private

    def row(check, calc)
      uptime = calc.percent(@period)
      budget = Budget.new(target: @policy.target_percent, monitored_seconds: calc.monitored_seconds(@period),
                          used_seconds: calc.downtime_seconds(@period))
      Row.new(check: check, uptime: uptime, budget: budget,
              verdict: Verdict.call(lowest: uptime, target: @policy.target_percent, warning: @policy.warning_percent))
    end
  end
end
