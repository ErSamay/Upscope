module Reports
  # Sends one workspace's monthly report (spec 028). The delivery row comes first, so a second run sends nothing.
  # Recipients: confirmed owners, admins and members who keep monthly reports on. The report is built once.
  class DeliverForAccount
    def initialize(account, month:, now: Time.current)
      @account = account
      @month = month.beginning_of_month
      @now = now
    end

    # Returns the number of emails sent, or nil when this month was already sent.
    def call
      delivery = @account.report_deliveries.create!(month: @month)
      report = MonthlyReport.new(@account, month: @month, now: @now)
      users = recipients
      users.each do |user|
        user.regenerate_report_unsubscribe_token if user.report_unsubscribe_token.nil?
        ReportMailer.monthly(user, report).deliver_now
      end
      delivery.update!(sent_at: Time.current, recipients_count: users.size)
      users.size
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    private

    def recipients
      User.where(id: @account.memberships.where(role: %w[owner admin member]).select(:user_id))
          .where(monthly_report_enabled: true).where.not(confirmed_at: nil).order(:id).to_a
    end
  end
end
