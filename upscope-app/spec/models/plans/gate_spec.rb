require "rails_helper"

RSpec.describe Plans::Gate do
  let(:account) { create(:account, :free) }
  let(:gate) { described_class.new(account) }

  it "answers features, limits and remaining room per plan" do
    create(:status_page, account: account)

    expect(gate.feature?(:api)).to be(true)
    expect(gate.feature?(:webhooks)).to be(false)
    expect(gate.remaining(:status_pages)).to eq(0)
    expect(gate.remaining(:monitors)).to eq(50)
    expect(gate.allowed_intervals).to eq([ 300, 600, 900, 1800, 3600 ])
    expect(described_class.new(create(:account, :business)).allowed_intervals).to eq(Check::INTERVALS)
  end

  it "raises LimitReached with a message for counted limits and features" do
    create(:status_page, account: account)

    expect { gate.check!(:status_pages) }.to raise_error(Plans::LimitReached, "Your plan allows 1 status pages.") { expect(it.key).to eq(:status_pages) }
    expect { gate.check!(:webhooks) }.to raise_error(Plans::LimitReached, "Webhook alerts is not part of your plan. Upgrade to use it.")
    expect(gate.check!(:monitors)).to be(true)
    expect(gate.check!(:api)).to be(true)
  end
end
