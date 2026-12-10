module Public
  # Finds the status page of a public request (specs 021 and 022): by slug on our host, or by the custom domain.
  # Also knows the visitor's password cookie and the page's own address.
  module StatusPageLookup
    extend ActiveSupport::Concern

    included do
      helper_method :custom_domain_request?, :status_page_home_path, :status_page_access_path, :status_page_subscriptions_path
    end

    private

    def find_status_page
      page = params[:slug] ? StatusPage.find_by(slug: params[:slug]) : StatusPage.for_host(request.host)
      raise ActiveRecord::RecordNotFound if page.nil?

      page
    end

    def custom_domain_request?
      params[:slug].nil?
    end

    def status_page_home_path(page)
      custom_domain_request? ? "/" : public_status_page_path(slug: page.slug)
    end

    def status_page_access_path(page)
      custom_domain_request? ? custom_domain_status_page_access_path : public_status_page_access_path(slug: page.slug)
    end

    def status_page_subscriptions_path(page)
      custom_domain_request? ? custom_domain_status_page_subscriptions_path : public_status_page_subscriptions_path(slug: page.slug)
    end

    def access_cookie_name(page) = "sp_#{page.id}"

    def access_granted?(page)
      return true unless page.protected?

      value = cookies.encrypted[access_cookie_name(page)].to_s
      value.present? && ActiveSupport::SecurityUtils.secure_compare(value, page.access_token)
    end

    def no_index
      response.headers["X-Robots-Tag"] = "noindex, nofollow"
    end

    def private_no_store
      response.headers["Cache-Control"] = "private, no-store"
    end
  end
end
