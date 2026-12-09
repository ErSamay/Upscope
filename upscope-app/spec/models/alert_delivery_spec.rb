require "rails_helper"

RSpec.describe AlertDelivery, type: :model do
  it "starts pending at sequence 0" do
    expect(create(:alert_delivery)).to have_attributes(status: "pending", sequence: 0, attempts: 0)
  end

  it "accepts known events and statuses only" do
    expect(build(:alert_delivery, event: "sideways")).not_to be_valid
    expect(build(:alert_delivery, status: "lost")).not_to be_valid
    expect(build(:alert_delivery, event: "up", status: "skipped")).to be_valid
  end

  it "allows one row per incident, channel, event and sequence" do
    first = create(:alert_delivery)
    attrs = first.attributes.slice("account_id", "incident_id", "alert_channel_id", "event", "sequence")

    expect { described_class.create!(attrs) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect { described_class.create!(attrs.merge("event" => "up")) }.to change(described_class, :count).by(1)
    expect { described_class.create!(attrs.merge("sequence" => 1)) }.to change(described_class, :count).by(1)
  end
end
