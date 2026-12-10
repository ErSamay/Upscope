module Public
  # The confirmation link of the double opt-in (spec 023). A GET that changes state, the accepted pattern: the token
  # does only this, and the only result is "confirmed". Valid for 48 hours after the last confirmation email.
  class SubscriptionConfirmationsController < ActionController::Base
    include SubscriberLookup

    def show
      return render(:expired, status: :gone) if !@subscriber.confirmed? && (@subscriber.unsubscribed? || @subscriber.confirmation_expired?)

      @subscriber.confirm!
      redirect_to "#{status_page_link(@page)}?notice=subscribed", status: :see_other, allow_other_host: true
    end
  end
end
