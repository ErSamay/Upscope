require "rails_helper"

RSpec.describe Monitoring::Transition do
  def transition(from, to)
    described_class.new(check_id: 1, from: from, to: to, at: Time.current, first_failure_at: nil)
  end

  it "knows when the status changed" do
    expect(transition("up", "verifying")).to be_changed
    expect(transition("up", "up")).not_to be_changed
  end

  it "knows when a check went down" do
    expect(transition("verifying", "down")).to be_went_down
    expect(transition("down", "down")).not_to be_went_down
    expect(transition("up", "verifying")).not_to be_went_down
  end

  it "knows when a check recovered" do
    expect(transition("down", "up")).to be_recovered
    expect(transition("verifying", "up")).not_to be_recovered
    expect(transition("up", "up")).not_to be_recovered
  end
end
