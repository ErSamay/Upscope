require "rails_helper"

# == Schema Information
#
# Table name: check_groups
# Database name: primary
#
#  id         :bigint           not null, primary key
#  name       :string(100)      not null
#  position   :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#
# Indexes
#
#  index_check_groups_on_account_and_lower_name  (account_id, lower((name)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
RSpec.describe CheckGroup do
  it "needs a name unique per account, ignoring case" do
    group = create(:check_group, name: "  Production   API ")
    expect(group.name).to eq("Production API")
    expect(build(:check_group, account: group.account, name: "production api")).not_to be_valid
    expect(build(:check_group, name: "production api")).to be_valid
    expect(build(:check_group, name: "")).not_to be_valid
    expect(build(:check_group, name: "a" * 101)).not_to be_valid
  end

  it "leaves its monitors ungrouped when deleted" do
    group = create(:check_group)
    check = create(:check, account: group.account, check_group: group)

    group.destroy!

    expect(check.reload.check_group_id).to be_nil
  end

  it "orders by position, then name" do
    account = create(:account)
    b = create(:check_group, account: account, name: "B", position: 1)
    a = create(:check_group, account: account, name: "a", position: 1)
    first = create(:check_group, account: account, name: "Z", position: 0)

    expect(account.check_groups.ordered).to eq([ first, a, b ])
  end
end
