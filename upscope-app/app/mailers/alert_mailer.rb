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
