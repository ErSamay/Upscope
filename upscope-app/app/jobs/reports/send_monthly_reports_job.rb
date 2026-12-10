module Reports
  # Hourly (spec 028). Sends last month's report to every workspace whose local date is the 1st and local hour 9
  # or later, once: a later run the same day still sends it if the server was down at 09:00.
  class SendMonthlyReportsJob < ApplicationJob
    SEND_HOUR = 9

    queue_as :maintenance

    def perform(now: Time.current)
      Account.where(id: Check.select(:account_id)).find_each do |account|
        local = now.in_time_zone(account.timezone)
        next unless local.day == 1 && local.hour >= SEND_HOUR

        month = local.to_date.prev_month
        next if account.report_deliveries.exists?(month: month)

        DeliverForAccount.new(account, month: month, now: now).call
      end
    end
  end
end
