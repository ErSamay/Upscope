module StatusPages
  # Links to a public status page from emails and jobs (spec 023): its verified custom domain, else APP_HOST.
  module Urls
    def self.page(page)
      helpers = Rails.application.routes.url_helpers
      options = Rails.application.config.action_mailer.default_url_options || {}
      if page.custom_domain_live?
        helpers.custom_domain_status_page_url(host: page.custom_domain, protocol: options[:protocol] || "https", port: nil)
      else
        helpers.public_status_page_url(page.slug, **options)
      end
    end
  end
end
