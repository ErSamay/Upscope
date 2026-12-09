require "rails_helper"

# == Schema Information
#
# Table name: memberships
# Database name: primary
#
#  id         :bigint           not null, primary key
#  role       :string           default("owner"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_memberships_on_account_id_and_user_id  (account_id,user_id) UNIQUE
#  index_memberships_on_user_id                 (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (user_id => users.id)
#
RSpec.describe Membership, type: :model do
  subject { build(:membership) }

  it { is_expected.to belong_to(:account) }
  it { is_expected.to belong_to(:user) }

  it "has the four roles as strings" do
    expect(described_class.roles).to eq(
      "owner" => "owner", "admin" => "admin", "member" => "member", "notify_only" => "notify_only"
    )
  end

  it "rejects an unknown role" do
    subject.role = "king"
    expect(subject).not_to be_valid
  end

  it "allows a user only once per account" do
    existing = create(:membership)
    duplicate = build(:membership, account: existing.account, user: existing.user)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:user_id]).to be_present
  end
end
