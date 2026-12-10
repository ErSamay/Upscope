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
    @when = Alerting::ExpiryWording.when(@reminder)
    @subject_name = Alerting::ExpiryWording.subject_name(@reminder)

    Time.use_zone(user.timezone) do
      mail(to: user.email, subject: t("alert_mailer.expiry.#{@reminder.kind}.subject", name: @subject_name, when: @when))
    end
  end

  # Storm started and storm ended (spec 020). The text is the chat message's.
  def storm(delivery)
    summary = Alerting::StormSummary.new(delivery.alert_storm)
    @message = Alerting::MessageBuilder.new(delivery).call
    user = delivery.alert_channel.membership.user
    subject = if delivery.event_storm_started?
      t("alert_mailer.storm.started_subject", count: summary.total)
    else
      t("alert_mailer.storm.ended_subject", back: summary.back_up, total: summary.total)
    end
    mail(to: user.email, subject: subject)
  end

  # "Send test" on the Integrations page (spec 017).
  def test_alert(channel)
    user = channel.membership.user
    @integrations_url = Alerting::Urls.integrations
    mail(to: user.email, subject: t("alert_mailer.test_alert.subject"))
  end

  private

  def alert(delivery, event)
    @incident = delivery.incident
    @check = @incident.check
    user = delivery.alert_channel.membership.user
    headers["X-Upscope-Incident"] = @incident.id.to_s

    # A reminder (spec 019) says how long it has been down.
    subject = if event == :down && delivery.sequence.positive?
      t("alert_mailer.down.reminder_subject", name: @check.name, duration: Incidents::DurationLabel.call(@incident.duration_seconds))
    else
      t("alert_mailer.#{event}.subject", name: @check.name)
    end
    Time.use_zone(user.timezone) { mail(to: user.email, subject: subject) }
  end
end
