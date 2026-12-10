module StatusPages
  # Every 10 minutes (spec 022): checks pending custom domains, fails them after 72 hours, and re-checks each
  # verified domain about once a day.
  class VerifyPendingDomainsJob < ApplicationJob
    PENDING_WINDOW = 72.hours
    RECHECK_AFTER = 1.day

    queue_as :maintenance

    def perform(now: Time.current)
      StatusPage.domain_pending.find_each do |page|
        if page.domain_pending_since && page.domain_pending_since < now - PENDING_WINDOW
          page.update_columns(domain_status: "failed", updated_at: now)
          StatusPage.forget_host(page.custom_domain)
        else
          VerifyDomain.new(page, now: now).call
        end
      end

      StatusPage.domain_verified.where(domain_checked_at: ...(now - RECHECK_AFTER)).or(StatusPage.domain_verified.where(domain_checked_at: nil))
                .find_each { VerifyDomain.new(it, now: now).call }
    end
  end
end
