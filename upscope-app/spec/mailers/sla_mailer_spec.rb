require "rails_helper"

RSpec.describe SlaMailer do
  it "names the policy and the numbers" do
    policy = create(:sla_policy, name: "API promise")
    mail = described_class.with(user: create(:user), policy: policy, lowest: 99.2).breached

    expect(mail.subject).to eq("SLA breached: API promise")
    expect(mail.text_part.body.to_s).to include("Lowest uptime 99.200%").and include("/settings/sla/#{policy.id}")
  end
end
