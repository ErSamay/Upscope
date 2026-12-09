require "rails_helper"

RSpec.describe Checks::StatusCountsQuery do
  it "counts every status, with zeros, for one account" do
    account = create(:account)
    create_list(:check, 2, account: account, status: "up")
    create(:check, account: account, status: "down")
    create(:check, status: "down")

    counts = described_class.new.call(account)

    expect(counts).to eq("pending" => 0, "up" => 2, "verifying" => 0, "down" => 1, "paused" => 0, "maintenance" => 0)
  end
end
