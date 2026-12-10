require "rails_helper"

RSpec.describe ReportMailer do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.sole.tap { it.update!(name: "Acme", created_at: Time.zone.parse("2026-10-01")) } }

  it "has the month in the subject, the first 20 monitors, the report link and one-click unsubscribe" do
    22.times { |n| create(:check, account: account, name: format("m%02d", n), created_at: Time.zone.parse("2026-10-01")) }
    report = Reports::MonthlyReport.new(account, month: Date.new(2026, 11, 1), now: Time.zone.parse("2026-12-01 10:00"))

    mail = described_class.monthly(user, report)

    expect(mail.subject).to eq("Your Upscope report for November 2026")
    body = mail.text_part.body.to_s
    expect(body).to include("Acme: November 2026").and include("- m19:").and include("and 2 more monitors").and include("/reports/2026-11")
    expect(body).not_to include("- m20:")
    expect(mail["List-Unsubscribe"].value).to eq("<http://example.com/reports/unsubscribe/#{user.report_unsubscribe_token}>")
    expect(mail["List-Unsubscribe-Post"].value).to eq("List-Unsubscribe=One-Click")
  end
end
