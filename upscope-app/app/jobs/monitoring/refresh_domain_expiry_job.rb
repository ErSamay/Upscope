module Monitoring
  # Daily RDAP lookup of domain expiry (spec 015). One request per distinct registrable domain,
  # at most one per second, and none for a domain looked up in the last 20 hours.
  class RefreshDomainExpiryJob < ApplicationJob
    queue_as :maintenance

    SKIP_WITHIN = 20.hours
    THROTTLE_SECONDS = 1
    COLUMNS = %i[domain_name domain_expires_at domain_checked_at domain_lookup_status domain_lookup_error].freeze

    def perform
      @now = Time.current
      client = Rdap::Client.new
      first = true
      candidates.group_by { |check| DomainName.registrable(check.target_host) }.except(nil).each do |domain, checks|
        recent = checks.find { |check| check.domain_name == domain && check.domain_checked_at&.after?(@now - SKIP_WITHIN) }
        if recent
          copy(recent, checks)
          next
        end

        sleep(THROTTLE_SECONDS) unless first
        first = false
        Check.where(id: checks.map(&:id)).update_all(lookup(client, domain))
      end
    end

    private

    def candidates
      kinds = CheckTypes::ALL.select { it.target_kind.in?(%i[url host]) }.map(&:key)
      Check.where(domain_expiry_reminders: true, kind: kinds).where.not(status: "paused")
           .select(:id, :kind, :target, *COLUMNS).to_a
    end

    # Checks added since the last lookup get the same values without a request.
    def copy(source, checks)
      others = checks.reject { it.domain_name == source.domain_name && it.domain_checked_at == source.domain_checked_at }
      Check.where(id: others.map(&:id)).update_all(COLUMNS.to_h { [ it, source[it] ] }) if others.any?
    end

    def lookup(client, domain)
      base = { domain_name: domain, domain_checked_at: @now }
      base.merge(domain_expires_at: client.expiration_for(domain), domain_lookup_status: "ok", domain_lookup_error: nil)
    rescue Rdap::Unsupported
      Rails.logger.info("[rdap] no RDAP server for #{domain}")
      base.merge(domain_expires_at: nil, domain_lookup_status: "unsupported_tld", domain_lookup_error: nil)
    rescue Rdap::NotFound
      base.merge(domain_expires_at: nil, domain_lookup_status: "not_found", domain_lookup_error: nil)
    rescue Rdap::LookupError => error
      # The last known date stays.
      base.merge(domain_lookup_status: "error", domain_lookup_error: error.message.truncate(255))
    end
  end
end
