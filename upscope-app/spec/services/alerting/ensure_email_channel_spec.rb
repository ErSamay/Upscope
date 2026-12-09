require "rails_helper"

RSpec.describe Alerting::EnsureEmailChannel do
  let(:membership) { create(:membership) }

  it "creates the channel once" do
    channel = described_class.new(membership).call

    expect(channel).to have_attributes(kind: "email", name: membership.user.email, account_id: membership.account_id,
                                       notify_down: true, notify_up: true)
    expect { described_class.new(membership.reload).call }.not_to change(AlertChannel, :count)
  end

  it "updates the name after an email change" do
    channel = described_class.new(membership).call
    membership.user.update_columns(email: "changed@example.com")

    expect { described_class.new(membership.reload).call }.to change { channel.reload.name }.to("changed@example.com")
  end
end
