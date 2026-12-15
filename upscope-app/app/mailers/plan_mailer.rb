# Plan change emails (spec 031).
class PlanMailer < ApplicationMailer
  def monitors_paused
    @user, @account = params.values_at(:user, :account)
    @checks = @account.checks.where(id: params[:check_ids]).ordered.to_a
    @plan = Plans::Catalog.find!(@account.plan_key)
    @plan_url = settings_plan_url
    mail(to: @user.email, subject: t("plan_mailer.monitors_paused.subject", count: @checks.size, account: @account.name))
  end
end
