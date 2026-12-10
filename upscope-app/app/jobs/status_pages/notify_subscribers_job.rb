module StatusPages
  # Sends one status page notification to its confirmed subscribers (spec 023).
  # Down: only if the incident is still open. Other due down rows of the same page (incidents that opened within a
  # minute, as in an alert storm) go out together as one grouped email. Up: only to people who could have got the down.
  # Each subscriber gets their own mail job, queued in batches of 100. Running twice sends nothing twice.
  class NotifySubscribersJob < ApplicationJob
    queue_as :default

    BATCH_SIZE = 100
    GROUP_WINDOW = 1.minute

    def perform(notification_id, now: Time.current)
      batch = claim(notification_id, now)
      return if batch.blank?

      first = batch.first
      recipients(first).find_in_batches(batch_size: BATCH_SIZE) do |subscribers|
        subscribers.each { |subscriber| mail_for(subscriber, batch).deliver_later }
      end
    end

    private

    # Locks the row and its group, marks them sent, and returns them. Empty when there is nothing to send.
    def claim(notification_id, now)
      StatusPageNotification.transaction do
        notification = StatusPageNotification.lock.find_by(id: notification_id)
        next [] if notification.nil? || notification.sent?
        next [] unless on_page?(notification.status_page_id, [ notification.incident.check_id ])
        next [] if notification.down? && !notification.incident.ongoing?

        batch = notification.down? ? [ notification, *group_for(notification, now) ] : [ notification ]
        count = recipients(notification).count
        StatusPageNotification.where(id: batch.map(&:id)).update_all(sent_at: now, recipients_count: count)
        batch
      end
    end

    # Unsent down rows of the same page whose incidents are still open and opened within a minute of this one.
    def group_for(notification, now)
      window_end = notification.incident.started_at + GROUP_WINDOW
      StatusPageNotification.down.unsent.where(status_page_id: notification.status_page_id)
                            .where.not(id: notification.id)
                            .joins(:incident).merge(Incident.ongoing).where(incidents: { started_at: ..[ window_end, now ].min })
                            .lock("FOR UPDATE OF status_page_notifications SKIP LOCKED")
                            .to_a
                            .select { on_page?(it.status_page_id, [ it.incident.check_id ]) }
    end

    def on_page?(page_id, check_ids)
      StatusPageCheck.exists?(status_page_id: page_id, check_id: check_ids)
    end

    # Up goes to people confirmed before the down was sent: the ones who got it.
    def recipients(notification)
      scope = StatusPageSubscriber.confirmed.where(status_page_id: notification.status_page_id)
      return scope unless notification.up?

      down_sent_at = StatusPageNotification.down.where(status_page_id: notification.status_page_id, incident_id: notification.incident_id)
                                           .pick(:sent_at)
      scope.where(confirmed_at: ..down_sent_at)
    end

    def mail_for(subscriber, batch)
      if batch.size > 1 then SubscriberMailer.grouped_down(subscriber, batch.map(&:id))
      elsif batch.first.down? then SubscriberMailer.down(subscriber, batch.first)
      else SubscriberMailer.up(subscriber, batch.first)
      end
    end
  end
end
