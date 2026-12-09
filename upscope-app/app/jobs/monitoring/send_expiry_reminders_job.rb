module Monitoring
  # Daily SSL and domain expiry reminders (spec 015). Records the thresholds reached and dispatches the smallest
  # new one. Safe to run twice: the unique index on expiry_reminders skips rows that exist, and only a row
  # created now is dispatched.
  class SendExpiryRemindersJob < ApplicationJob
    queue_as :maintenance

    def perform
      @now = Time.current
      Check.where(ssl_expiry_reminders: true).where.not(ssl_expires_at: nil).where.not(status: "paused").find_each do |check|
        remind(check, "ssl", check.ssl_expires_at) if check.ssl_expiry_applies?
      end
      Check.where(domain_expiry_reminders: true, domain_lookup_status: "ok").where.not(domain_expires_at: nil)
           .where.not(status: "paused").find_each do |check|
        remind(check, "domain", check.domain_expires_at)
      end
    end

    private

    def remind(check, kind, expires_at)
      days_left = ((expires_at - @now) / 1.day).floor
      already = check.expiry_reminders.where(kind: kind, expires_at: expires_at).pluck(:days_before)
      due = DueExpiryReminders.call(days_left: days_left, already: already)
      return if due.record.empty?

      ExpiryReminder.transaction do
        rows = due.record.map do |days|
          { account_id: check.account_id, check_id: check.id, kind: kind, expires_at: expires_at, days_before: days,
            dispatched: days == due.dispatch, created_at: @now }
        end
        inserted = ExpiryReminder.insert_all(rows, unique_by: :index_expiry_reminders_uniqueness, returning: %w[id days_before]).rows
        reminder_id = inserted.find { |_id, days| days == due.dispatch }&.first
        Alerting::Dispatch.new(source: ExpiryReminder.find(reminder_id), event: "#{kind}_expiry").call if reminder_id
      end
    end
  end
end
