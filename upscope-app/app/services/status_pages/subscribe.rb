module StatusPages
  # A visitor subscribes to a status page by email (spec 023). Double opt-in: sends a confirmation email at most once
  # an hour. Returns :invalid for a bad email, otherwise :check_inbox, also when the email is already subscribed,
  # so the answer never reveals who is subscribed.
  class Subscribe
    RESEND_AFTER = 1.hour

    def initialize(page, email, now: Time.current)
      @page = page
      @email = email.to_s
      @now = now
    end

    def call
      subscriber = StatusPageSubscriber.find_or_initialize_by(status_page: @page, email: StatusPageSubscriber.normalize_value_for(:email, @email))
      return :check_inbox if subscriber.confirmed?

      # Someone who unsubscribed must confirm again.
      subscriber.assign_attributes(unsubscribed_at: nil, confirmed_at: nil) if subscriber.unsubscribed?
      send_now = subscriber.confirmation_sent_at.nil? || subscriber.confirmation_sent_at < @now - RESEND_AFTER
      subscriber.confirmation_sent_at = @now if send_now
      return :invalid unless save(subscriber)

      SubscriberMailer.confirmation(subscriber).deliver_later if send_now
      :check_inbox
    end

    private

    # Two requests for the same new email at once: the unique index stops the second, which then just reports success.
    def save(subscriber)
      subscriber.save
    rescue ActiveRecord::RecordNotUnique
      true
    end
  end
end
