module Internal
  # Caddy's on-demand TLS "ask" endpoint (spec 022, docs/deploy/custom-domains.md). 200 only for a verified custom
  # domain and the right token, so nobody can make us request certificates for random hosts.
  class TlsPermissionsController < ActionController::API
    def show
      expected = ENV["TLS_ASK_TOKEN"].to_s
      token_ok = expected.present? && ActiveSupport::SecurityUtils.secure_compare(params[:token].to_s, expected)
      domain = params[:domain].to_s.downcase.chomp(".")
      allowed = token_ok && domain.present? && StatusPage.domain_verified.joins(:account).where(accounts: { plan_key: Plans::Catalog.keys_with(:custom_domain) }).exists?([ "lower(custom_domain) = ?", domain ])
      head(allowed ? :ok : :not_found)
    end
  end
end
