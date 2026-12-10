module Public
  # The subscribe form of a public status page (spec 023). Answers with a redirect back to the page and a notice.
  # The notice is the same whether or not the email was already subscribed. Not found when the page takes no
  # subscribers or the visitor has not unlocked a protected page.
  # No forgery token, as with the password form (spec 022): public pages use no session. Double opt-in and the rate
  # limits stop the form being used to mail people.
  class StatusPageSubscriptionsController < ActionController::Base
    include StatusPageLookup

    layout "public"
    skip_forgery_protection

    rate_limit to: 5, within: 1.hour, store: RATE_LIMIT_STORE, name: "ip", with: -> { back_with(:too_many) }
    rate_limit to: 20, within: 1.hour, store: RATE_LIMIT_STORE, name: "page",
               by: -> { params[:slug] || request.host }, with: -> { back_with(:too_many) }

    rescue_from ActiveRecord::RecordNotFound, with: -> { render "public/status_pages/not_found", status: :not_found }

    def create
      @page = find_status_page
      raise ActiveRecord::RecordNotFound unless @page.subscriptions_enabled && access_granted?(@page)

      result = StatusPages::Subscribe.new(@page, params[:email]).call
      back_with(result == :invalid ? :invalid_email : :check_inbox)
    end

    private

    def back_with(notice)
      @page ||= find_status_page
      redirect_to "#{status_page_home_path(@page)}?notice=#{notice}", status: :see_other
    end
  end
end
