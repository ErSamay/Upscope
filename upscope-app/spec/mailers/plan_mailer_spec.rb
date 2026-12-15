require "rails_helper"

RSpec.describe PlanMailer do
  it "lists the paused monitors and links the plan page" do
    account = create(:account, :free, name: "Acme")
    check = create(:check, account: account, name: "Website")

    mail = described_class.with(user: create(:user), account: account, check_ids: [ check.id ]).monitors_paused

    expect(mail.subject).to eq("1 monitor paused in Acme")
    expect(mail.text_part.body.to_s).to include("- Website").and include("/settings/plan").and include("no data was deleted")
  end
end
