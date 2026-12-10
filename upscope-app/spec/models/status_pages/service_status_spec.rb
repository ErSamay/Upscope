require "rails_helper"

RSpec.describe StatusPages::ServiceStatus do
  it "maps every check status" do
    expect(Check.statuses.keys.index_with { described_class.call(it) })
      .to eq("pending" => :operational, "up" => :operational, "verifying" => :degraded, "down" => :down,
             "paused" => :paused, "maintenance" => :maintenance)
  end
end
