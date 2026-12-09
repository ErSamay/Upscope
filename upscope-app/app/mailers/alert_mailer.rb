# Down and up alerts (spec 007). Called by Alerting::Channels::EmailChannel inside a job.
# Times use the recipient's timezone.
class AlertMailer < ApplicationMailer
  helper IncidentsHelper

  def down(delivery)
    alert(delivery, :down)
  end

  def up(delivery)
    alert(delivery, :up)
  end

  # SSL and domain expiry reminders (spec 015).
  def expiry(delivery)
    @reminder = delivery.expiry_reminder
    @check = @reminder.check
    user = delivery.alert_channel.membership.user
    days = ((@reminder.expires_at - Time.current) / 1.day).floor
    @when = if days <= 0 then t("alert_mailer.expiry.today")
    elsif days == 1 then t("alert_mailer.expiry.tomorrow")
    else t("alert_mailer.expiry.in_days", count: days)
    end
    @subject_name = @reminder.ssl? ? @check.target_host : (@check.domain_name || @check.target_host)

    Time.use_zone(user.timezone) do
      mail(to: user.email, subject: t("alert_mailer.expiry.#{@reminder.kind}.subject", name: @subject_name, when: @when))
    end
  end

  private

  def alert(delivery, event)
    @incident = delivery.incident
    @check = @incident.check
    user = delivery.alert_channel.membership.user
    headers["X-Upscope-Incident"] = @incident.id.to_s

    Time.use_zone(user.timezone) do
      mail(to: user.email, subject: t("alert_mailer.#{event}.subject", name: @check.name))
    end
  end
end
