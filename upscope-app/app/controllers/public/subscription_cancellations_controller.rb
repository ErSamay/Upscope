module Public
  # Unsubscribe (spec 023). The GET only shows a button, because mail scanners follow links.
  # The POST unsubscribes: from that button, and from mail providers' RFC 8058 one-click requests, which carry no
  # forgery token. The token in the URL is the authorization.
  class SubscriptionCancellationsController < ActionController::Base
    include SubscriberLookup

    skip_forgery_protection only: :create

    def new; end

    def create
      @subscriber.unsubscribe!
      render :done
    end
  end
end
