require "rails_helper"

RSpec.describe Monitoring::RunCheck do
  let(:check) { create(:check, target: "https://example.com/") }

  before { stub_dns("example.com" => "93.184.215.14") }

  it "runs the checker, applies the result, broadcasts the change and calls the hooks" do
    stub_request(:get, "https://example.com/").to_return(status: 200)
    expect(Monitoring::Hooks).to receive(:after_transition)
      .with(having_attributes(from: "pending", to: "up"), having_attributes(passed: true))

    expect { described_class.new(check).call }.to have_enqueued_job(Turbo::Streams::ActionBroadcastJob)
    expect(check.reload).to be_up
    expect(CheckResult.count).to eq(1)
  end

  it "does not broadcast when the status stays the same" do
    check.update_columns(status: "up")
    stub_request(:get, "https://example.com/").to_return(status: 200)
    expect(Monitoring::Hooks).to receive(:after_transition)

    expect { described_class.new(check).call }.not_to have_enqueued_job(Turbo::Streams::ActionBroadcastJob)
  end

  it "stops when the check was paused meanwhile" do
    stub_request(:get, "https://example.com/").to_return(status: 200)
    Check.where(id: check.id).update_all(status: "paused")
    expect(Monitoring::Hooks).not_to receive(:after_transition)

    expect(described_class.new(check).call).to be_nil
  end

  it "broadcasts to the account's checks stream with the row partial" do
    stub_request(:get, "https://example.com/").to_return(status: 503)
    expect(Turbo::StreamsChannel).to receive(:broadcast_replace_later_to)
      .with([ check.account, :checks ], target: "check_#{check.id}", partial: "dashboard/checks/check", locals: { check: check })

    described_class.new(check).call
  end
end
