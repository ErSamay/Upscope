module StatusPages
  # Called from Monitoring::Hooks and PauseCheck when an incident opens or resolves (spec 023).
  # Opened: a down row per status page that shows the check and takes subscribers, sent after the page's delay.
  # Resolved: an up row, sent now, only for pages whose down email went out.
  class ScheduleSubscriberNotifications
    def initialize(incident, event)
      @incident = incident
      @event = event.to_sym
    end

    def call
      @event == :down ? schedule_down : schedule_up
    end

    private

    def pages
      # No notifications while the plan lacks subscribers (spec 031).
      StatusPage.where(subscriptions_enabled: true, account_id: @incident.account_id)
                .joins(:account).where(accounts: { plan_key: Plans::Catalog.keys_with(:subscribers) })
                .where(id: StatusPageCheck.where(check_id: @incident.check_id).select(:status_page_id))
    end

    def schedule_down
      pages.find_each do |page|
        notification = create(page, :down) or next
        NotifySubscribersJob.set(wait: page.subscriber_delay_minutes.minutes).perform_later(notification.id)
      end
    end

    def schedule_up
      sent_down = StatusPageNotification.down.where(incident_id: @incident.id).where.not(sent_at: nil)
      StatusPage.where(id: sent_down.select(:status_page_id)).find_each do |page|
        notification = create(page, :up) or next
        NotifySubscribersJob.perform_later(notification.id)
      end
    end

    # Nil when the row exists already (a retried hook).
    def create(page, event)
      StatusPageNotification.create!(status_page: page, incident: @incident, event: event)
    rescue ActiveRecord::RecordNotUnique
      nil
    end
  end
end
