require "rails_helper"

RSpec.describe Monitoring::BroadcastCheck do
  let(:check) { create(:check) }

  it "replaces the row and refreshes the dashboard" do
    expect(Turbo::StreamsChannel).to receive(:broadcast_replace_later_to)
      .with([ check.account, :checks ], target: "check_#{check.id}", partial: "dashboard/checks/check", locals: { check: check })
    expect(Turbo::StreamsChannel).to receive(:broadcast_refresh_later_to).with(check.account, :dashboard)

    described_class.new(check).call
  end
end
