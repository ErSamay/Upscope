module StatusPages
  # Checks a page's custom domain DNS (spec 022). Verified when the CNAME points at STATUS_CNAME_TARGET, or when
  # the A and AAAA records equal the target's (providers that flatten CNAMEs). Saves what DNS returned.
  # A verified domain that fails 3 checks in a row goes back to pending. Returns true when verified.
  class VerifyDomain
    DEMOTE_AFTER = 3

    def self.target
      ENV.fetch("STATUS_CNAME_TARGET", "").strip.downcase.chomp(".").presence
    end

    def initialize(page, lookup: DnsLookup.new, now: Time.current)
      @page = page
      @lookup = lookup
      @now = now
    end

    def call
      domain = @page.custom_domain
      target = self.class.target
      return false if domain.nil? || target.nil?

      cname = @lookup.cname(domain)
      addresses = cname ? [] : @lookup.addresses(domain)
      verified = cname == target || (addresses.any? && addresses == @lookup.addresses(target))
      save(verified, answer(cname, addresses))
      verified
    end

    private

    def answer(cname, addresses)
      return "CNAME #{cname}" if cname
      return addresses.join(", ").truncate(255) if addresses.any?

      I18n.t("status_pages.domain.no_record")
    end

    def save(verified, answer)
      changes = { domain_checked_at: @now, domain_dns_answer: answer }
      if verified
        changes.merge!(domain_status: "verified", domain_verified_at: @page.domain_verified_at || @now, domain_failed_checks: 0)
      elsif @page.domain_verified?
        failed = @page.domain_failed_checks + 1
        changes[:domain_failed_checks] = failed
        changes.merge!(domain_status: "pending", domain_pending_since: @now, domain_verified_at: nil, domain_failed_checks: 0) if failed >= DEMOTE_AFTER
      end
      @page.update_columns(**changes, updated_at: @now)
      StatusPage.forget_host(@page.custom_domain)
    end
  end
end
