# Emails to status page subscribers (spec 023). Privacy rule of spec 021: the service's display name and times only,
# never the target or the cause. Every email carries the RFC 8058 one-click unsubscribe headers, except the
# confirmation, which goes to someone who has not subscribed yet. Times use the account's timezone.
class SubscriberMailer < ApplicationMailer
  def confirmation(subscriber)
    setup(subscriber)
    @confirm_url = subscription_confirmation_url(subscriber.token)
    mail(to: subscriber.email, subject: t(".subject", page: @page.name))
  end

  def down(subscriber, notification)
    return unless setup(subscriber, unsubscribe: true)

    @incident = notification.incident
    @service = service_name(@incident.check_id)
    in_zone { mail(to: subscriber.email, subject: t(".subject", service: @service, page: @page.name)) }
  end

  def grouped_down(subscriber, notification_ids)
    return unless setup(subscriber, unsubscribe: true)

    incidents = Incident.where(id: StatusPageNotification.where(id: notification_ids).select(:incident_id)).order(:started_at, :id)
    names = @page.status_page_checks.includes(:check).index_by(&:check_id)
    @services = incidents.filter_map { |incident| names[incident.check_id] && [ names[incident.check_id].public_name, incident ] }
    in_zone { mail(to: subscriber.email, subject: t(".subject", count: @services.size, page: @page.name)) }
  end

  def up(subscriber, notification)
    return unless setup(subscriber, unsubscribe: true)

    @incident = notification.incident
    @service = service_name(@incident.check_id)
    in_zone { mail(to: subscriber.email, subject: t(".subject", service: @service, page: @page.name)) }
  end

  private

  # False when the subscriber has left since the mail was queued: then no email goes out.
  def setup(subscriber, unsubscribe: false)
    @subscriber = subscriber
    @page = subscriber.status_page
    @page_url = StatusPages::Urls.page(@page)
    return true unless unsubscribe
    return false unless subscriber.confirmed?

    @unsubscribe_url = subscription_cancellation_url(subscriber.token)
    headers["List-Unsubscribe"] = "<#{@unsubscribe_url}>"
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"
    true
  end

  def service_name(check_id)
    @page.status_page_checks.includes(:check).find_by(check_id: check_id)&.public_name || @page.name
  end

  def in_zone(&)
    Time.use_zone(@page.account.timezone, &)
  end
end
