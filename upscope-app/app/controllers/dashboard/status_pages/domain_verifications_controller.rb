module Dashboard
  module StatusPages
    # "Check now" on the custom domain card (spec 022). A failed domain starts a new 72 hour window.
    class DomainVerificationsController < BaseController
      rate_limit to: 10, within: 1.minute, store: RATE_LIMIT_STORE,
                 with: -> { redirect_back_or_to status_pages_path, alert: t("dashboard.errors.rate_limited"), status: :see_other }

      def create
        page = authorize Current.account.status_pages.find(params[:status_page_id]), :update?
        return redirect_to(edit_status_page_path(page, tab: "settings"), status: :see_other) if page.custom_domain.nil?

        page.update_columns(domain_status: "pending", domain_pending_since: Time.current) if page.domain_failed?
        verified = ::StatusPages::VerifyDomain.new(page).call
        redirect_to edit_status_page_path(page, tab: "settings"), notice: t(verified ? ".verified" : ".pending"), status: :see_other
      end
    end
  end
end
