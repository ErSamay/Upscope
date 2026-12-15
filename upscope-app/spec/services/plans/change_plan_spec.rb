require "rails_helper"

RSpec.describe Plans::ChangePlan do
  let(:owner) { create(:user, :with_account) }
  let(:account) { owner.accounts.sole.tap { it.update!(plan_key: "team") } }

  it "sets the plan, applies the rules and emails the owners the paused monitors after commit" do
    Check.insert_all(Array.new(51) { |n| { account_id: account.id, name: "m#{n}", kind: "http", target: "https://m#{n}.example.com",
                                           interval_seconds: 300, timeout_seconds: 30, created_at: n.minutes.ago, updated_at: Time.current } })

    paused = nil
    expect { paused = described_class.new(account, to: "free").call }.to have_enqueued_mail(PlanMailer, :monitors_paused).once

    expect(account.reload.plan_key).to eq("free")
    expect(paused.map(&:name)).to eq([ "m0" ])
  end

  it "does nothing for the same plan and refuses an unknown plan" do
    expect(described_class.new(account, to: "team").call).to eq([])
    expect { described_class.new(account, to: "gold") }.to raise_error(KeyError)
  end
end
