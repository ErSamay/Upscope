# Worse-verdict emails for SLA policies (spec 029): at risk, breached.
class SlaMailer < ApplicationMailer
  before_action { @user, @policy, @lowest = params.values_at(:user, :policy, :lowest) }

  def at_risk
    deliver_verdict(:at_risk)
  end

  def breached
    deliver_verdict(:breached)
  end

  private

  def deliver_verdict(verdict)
    @verdict = verdict
    @policy_url = settings_sla_policy_url(@policy)
    mail(to: @user.email, subject: t("sla_mailer.subject.#{verdict}", name: @policy.name))
  end
end
