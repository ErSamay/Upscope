module Alerting
  # "expires today", "expires tomorrow" or "expires in 12 days", and the name a reminder is about (spec 015).
  # Shared by AlertMailer#expiry and Alerting::MessageBuilder (spec 017).
  module ExpiryWording
    def self.when(reminder, now: Time.current)
      days = ((reminder.expires_at - now) / 1.day).floor
      if days <= 0 then I18n.t("alert_mailer.expiry.today")
      elsif days == 1 then I18n.t("alert_mailer.expiry.tomorrow")
      else I18n.t("alert_mailer.expiry.in_days", count: days)
      end
    end

    def self.subject_name(reminder)
      check = reminder.check
      reminder.ssl? ? check.target_host : (check.domain_name || check.target_host)
    end
  end
end
