module Public
  # Finds the subscriber of an email link by its token (spec 023). Unknown tokens are not found.
  # These pages are personal: never cached, never indexed.
  module SubscriberLookup
    extend ActiveSupport::Concern

    included do
      helper_method :status_page_link
      layout "public"
      before_action :find_subscriber
      rescue_from ActiveRecord::RecordNotFound, with: -> { render "public/status_pages/not_found", status: :not_found }
    end

    private

    def find_subscriber
      response.headers["Cache-Control"] = "private, no-store"
      response.headers["X-Robots-Tag"] = "noindex, nofollow"
      @subscriber = StatusPageSubscriber.includes(:status_page).find_by!(token: params[:token].to_s)
      @page = @subscriber.status_page
    end

    # Links arrive on APP_HOST, so a page without a verified custom domain stays on this host.
    def status_page_link(page)
      page.custom_domain_live? ? StatusPages::Urls.page(page) : public_status_page_path(slug: page.slug)
    end
  end
end
