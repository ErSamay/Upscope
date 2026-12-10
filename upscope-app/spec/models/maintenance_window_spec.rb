require "rails_helper"

# == Schema Information
#
# Table name: maintenance_windows
# Database name: primary
#
#  id               :bigint           not null, primary key
#  applies_to_all   :boolean          default(FALSE), not null
#  day_of_month     :integer
#  duration_minutes :integer          not null
#  enabled          :boolean          default(TRUE), not null
#  ends_on          :date
#  kind             :string           not null
#  name             :string(100)      not null
#  start_time       :time             not null
#  starts_on        :date             not null
#  time_zone        :string           not null
#  weekdays         :integer          default([]), not null, is an Array
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint           not null
#
# Indexes
#
#  index_maintenance_windows_on_account_id  (account_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
RSpec.describe MaintenanceWindow do
  let(:account) { create(:account) }

  def window(**attrs) = build(:maintenance_window, account: account, **attrs)

  it "validates per kind" do
    expect(window).to be_valid
    expect(window(name: "")).not_to be_valid
    expect(window(duration_minutes: 4)).not_to be_valid
    expect(window(duration_minutes: 10_080)).to be_valid
    expect(window(kind: "daily", duration_minutes: 1441)).not_to be_valid
    expect(window(kind: "weekly").tap(&:valid?).errors[:weekdays]).to eq([ "need at least one day" ])
    expect(window(kind: "weekly", weekdays: [ "7" ])).not_to be_valid
    expect(window(kind: "weekly", weekdays: [ "", "0", "3" ]).tap(&:valid?).weekdays).to eq([ 0, 3 ])
    expect(window(kind: "monthly")).not_to be_valid
    expect(window(kind: "monthly", day_of_month: 32)).not_to be_valid
    expect(window(kind: "daily", ends_on: Date.new(2026, 12, 1)).tap(&:valid?).errors[:ends_on]).to eq([ "must be on or after the start date" ])
    expect(window(time_zone: "Mars/Olympus")).not_to be_valid
  end

  it "drops fields that do not belong to the kind" do
    once = window(kind: "once", weekdays: [ 1 ], day_of_month: 5, ends_on: Date.new(2027, 1, 1)).tap(&:valid?)

    expect(once).to have_attributes(weekdays: [], day_of_month: nil, ends_on: nil)
  end

  it "needs monitors from the account unless it applies to all" do
    mine = create(:check, account: account)
    expect(window(applies_to_all: false).tap(&:valid?).errors[:maintenance_window_checks]).to be_present

    foreign = window(applies_to_all: false, maintenance_window_checks_attributes: [ { check_id: create(:check).id } ])
    expect(foreign.tap(&:valid?).errors[:maintenance_window_checks]).to eq([ "must belong to your account" ])

    expect(window(applies_to_all: false, maintenance_window_checks_attributes: [ { check_id: mine.id } ])).to be_valid
  end

  it "covers all the account's monitors, or the chosen ones" do
    a = create(:check, account: account)
    b = create(:check, account: account)
    create(:check)

    expect(create(:maintenance_window, account: account).covered_checks).to contain_exactly(a, b)
    chosen = create(:maintenance_window, account: account, applies_to_all: false, maintenance_window_checks_attributes: [ { check_id: a.id } ])
    expect(chosen.covered_checks).to eq([ a ])
  end

  it "knows its state" do
    now = Time.utc(2026, 12, 13, 3)
    expect(window.state(now)).to eq(:active)
    expect(window.state(now - 1.day)).to eq(:scheduled)
    expect(window.state(now + 1.day)).to eq(:ended)
    expect(window(enabled: false).state(now)).to eq(:disabled)
  end
end
