module Sla
  # Every 15 minutes (spec 029): evaluates each policy's current period and emails owners and admins when the
  # verdict gets worse (to at risk or breached) within the period. A new period starts from no verdict.
  class CheckPoliciesJob < ApplicationJob
    queue_as :maintenance

    def perform(now: Time.current)
      # Policies are kept, read-only and silent while the plan lacks SLA policies (spec 031).
      SlaPolicy.joins(:account).where(accounts: { plan_key: Plans::Catalog.keys_with(:sla_policies) })
               .includes(:account).find_each { |policy| check(policy, now) }
    end

    private

    def check(policy, now)
      period = policy.current_period(now)
      evaluation = Evaluation.new(policy, period: period, now: now)
      verdict = evaluation.verdict
      start = period.begin.to_date
      last = policy.last_verdict_period_start == start ? policy.last_verdict : nil

      notify(policy, verdict, evaluation.lowest_uptime) if %w[at_risk breached].include?(verdict) && Verdict.worse?(verdict, last)
      policy.update_columns(last_verdict: verdict, last_verdict_period_start: start, updated_at: Time.current)
    end

    def notify(policy, verdict, lowest)
      recipients = User.where(id: policy.account.memberships.where(role: %w[owner admin]).select(:user_id)).where.not(confirmed_at: nil)
      recipients.find_each { |user| SlaMailer.with(user: user, policy: policy, lowest: lowest.to_f).public_send(verdict).deliver_later }
    end
  end
end
