require "rails_helper"

# == Schema Information
#
# Table name: sla_policies
# Database name: primary
#
#  id                        :bigint           not null, primary key
#  covers_all                :boolean          default(TRUE), not null
#  last_verdict              :string
#  last_verdict_period_start :date
#  name                      :string(100)      not null
#  period                    :string           default("monthly"), not null
#  target_percent            :decimal(6, 3)    not null
#  warning_percent           :decimal(6, 3)    not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :bigint           not null
#
# Indexes
#
#  index_sla_policies_on_account_id  (account_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
RSpec.describe SlaPolicy do
  let(:account) { create(:account, timezone: "Asia/Kolkata") }

  it "needs a target from 90 to 99.999 and a warning above it" do
    expect(build(:sla_policy, account: account)).to be_valid
    expect(build(:sla_policy, target_percent: 89.9)).not_to be_valid
    expect(build(:sla_policy, target_percent: 100, warning_percent: 100)).not_to be_valid
    policy = build(:sla_policy, target_percent: 99.9, warning_percent: 99.9)
    expect(policy).not_to be_valid
    expect(policy.errors[:warning_percent]).to eq([ "must be greater than the target" ])
    expect(build(:sla_policy, warning_percent: 100.1)).not_to be_valid
  end

  it "covers all monitors or those in the chosen groups" do
    group = create(:check_group, account: account)
    grouped = create(:check, account: account, check_group: group)
    loose = create(:check, account: account)

    expect(create(:sla_policy, account: account).checks).to contain_exactly(grouped, loose)
    expect(create(:sla_policy, account: account, covers_all: false, check_groups: [ group ]).checks).to eq([ grouped ])
    expect(create(:sla_policy, account: account, covers_all: false).checks).to be_empty
  end

  it "refuses another account's group" do
    expect(build(:sla_policy, account: account, covers_all: false, check_groups: [ create(:check_group) ])).not_to be_valid
  end

  it "computes periods in the workspace timezone" do
    zone = ActiveSupport::TimeZone["Asia/Kolkata"]
    now = zone.local(2026, 8, 15, 12)

    expect(build(:sla_policy, account: account, period: "monthly").current_period(now)).to eq(zone.local(2026, 8, 1)...zone.local(2026, 9, 1))
    expect(build(:sla_policy, account: account, period: "quarterly").current_period(now)).to eq(zone.local(2026, 7, 1)...zone.local(2026, 10, 1))
    expect(build(:sla_policy, account: account, period: "yearly").current_period(now)).to eq(zone.local(2026, 1, 1)...zone.local(2027, 1, 1))
    expect(build(:sla_policy, account: account).previous_periods(2, now).map(&:begin)).to eq([ zone.local(2026, 7, 1), zone.local(2026, 6, 1) ])
  end
end
