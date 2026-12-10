# The monthly report email (spec 028). Carries the RFC 8058 one-click unsubscribe headers. Times use the workspace timezone.
class ReportMailer < ApplicationMailer
  EMAIL_ROWS = 20

  helper :reports

  def monthly(user, report)
    @user = user
    @report = report
    @rows = report.rows.first(EMAIL_ROWS)
    @more = [ report.rows.size - EMAIL_ROWS, 0 ].max
    @report_url = report_url(report.param)
    @unsubscribe_url = report_unsubscribe_url(user.report_unsubscribe_token)
    headers["List-Unsubscribe"] = "<#{@unsubscribe_url}>"
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"
    mail(to: user.email, subject: t(".subject", month: l(report.month, format: :month_year)))
  end
end
