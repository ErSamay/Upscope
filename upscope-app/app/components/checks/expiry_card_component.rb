module Checks
  # "SSL certificate" or "Domain" card on the monitor page (spec 015). kind is :ssl or :domain.
  class ExpiryCardComponent < ViewComponent::Base
    WARN_DAYS = 30
    DANGER_DAYS = 7
    COLORS = { up: "text-up", warn: "text-warn", down: "text-down", muted: "text-fg-muted" }.freeze

    def initialize(check:, kind:, now: Time.current)
      @check = check
      @kind = kind.to_sym
      raise ArgumentError, "Unknown expiry kind: #{kind}" unless %i[ssl domain].include?(@kind)

      @now = now
    end

    def call
      render(Ui::CardComponent.new(title: t("checks.expiry.#{@kind}.title"))) do
        tag.div(class: "space-y-1 text-sm") { safe_join([ main_line, *detail_lines ].compact) }
      end
    end

    private

    def main_line
      text, tone = state
      tag.p(text, class: "font-medium #{COLORS.fetch(tone)}", data: { tone: tone })
    end

    # [text, tone]
    def state
      return domain_state if @kind == :domain && @check.domain_lookup_status != "ok"
      return [ t("checks.expiry.not_checked"), :muted ] if expires_at.nil?

      days_state(expires_at)
    end

    def domain_state
      case @check.domain_lookup_status
      when nil then [ t("checks.expiry.not_checked"), :muted ]
      when "unsupported_tld" then [ t("checks.expiry.domain.unsupported"), :muted ]
      when "not_found" then [ t("checks.expiry.domain.not_found"), :muted ]
      else [ t("checks.expiry.could_not_check", error: @check.domain_lookup_error), :warn ]
      end
    end

    def days_state(time)
      days = ((time - @now) / 1.day).floor
      date = l(time.in_time_zone.to_date, format: :expiry)
      return [ t("checks.expiry.expired", count: -days, date: date), :down ] if days.negative?

      tone = if days < DANGER_DAYS then :down
      elsif days <= WARN_DAYS then :warn
      else :up
      end
      [ t("checks.expiry.expires_in", count: days, date: date), tone ]
    end

    def expires_at
      @kind == :ssl ? @check.ssl_expires_at : @check.domain_expires_at
    end

    def detail_lines
      @kind == :ssl ? ssl_lines : domain_lines
    end

    def ssl_lines
      [
        (detail(t("checks.expiry.ssl.issuer"), @check.ssl_issuer) if @check.ssl_issuer.present?),
        (detail(t("checks.expiry.ssl.subject"), @check.ssl_subject) if @check.ssl_subject.present?),
        checked_line(@check.ssl_checked_at)
      ]
    end

    def domain_lines
      lines = [ (detail(t("checks.expiry.domain.name"), @check.domain_name) if @check.domain_name.present?) ]
      if @check.domain_lookup_status == "error" && @check.domain_expires_at
        lines << detail(t("checks.expiry.domain.last_known"), l(@check.domain_expires_at.in_time_zone.to_date, format: :expiry))
      end
      lines << checked_line(@check.domain_checked_at)
    end

    def checked_line(time)
      return nil if time.nil?

      tag.p(t("checks.expiry.checked", time: Incidents::DurationLabel.call(@now - time)), class: "text-xs text-fg-muted")
    end

    def detail(label, value)
      tag.p(class: "text-fg-muted") { safe_join([ "#{label}: ", tag.span(value, class: "text-fg") ]) }
    end
  end
end
