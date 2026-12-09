require "rails_helper"

RSpec.describe Monitoring::DueExpiryReminders do
  def due(days_left, already = []) = described_class.call(days_left: days_left, already: already)

  it "does nothing before 30 days and after expiry" do
    expect(due(31)).to have_attributes(record: [], dispatch: nil)
    expect(due(-1)).to have_attributes(record: [], dispatch: nil)
  end

  it "sends 30 at 30 days" do
    expect(due(30)).to have_attributes(record: [ 30 ], dispatch: 30)
  end

  it "sends one reminder for a monitor added 10 days before expiry" do
    expect(due(10)).to have_attributes(record: [ 30, 14 ], dispatch: 14)
  end

  it "sends one reminder for a monitor added 2 days before expiry" do
    expect(due(2)).to have_attributes(record: [ 30, 14, 7, 3 ], dispatch: 3)
  end

  it "sends the next threshold once the earlier ones are recorded" do
    expect(due(7, [ 30, 14 ])).to have_attributes(record: [ 7 ], dispatch: 7)
    expect(due(0, [ 30, 14, 7, 3 ])).to have_attributes(record: [ 1 ], dispatch: 1)
  end

  it "sends nothing twice" do
    expect(due(13, [ 30, 14 ])).to have_attributes(record: [], dispatch: nil)
  end
end
