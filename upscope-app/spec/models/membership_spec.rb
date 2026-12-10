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

  describe "last owner rule (spec 026)" do
    let(:owner) { create(:membership, role: "owner") }

    it "keeps the last owner from stepping down or leaving" do
      expect(owner.update(role: "admin")).to be(false)
      expect(owner.errors[:base]).to eq([ "A workspace needs at least one owner." ])
      expect(owner.destroy).to be(false)
    end

    it "allows it when another owner exists" do
      create(:membership, account: owner.account, role: "owner")

      expect(owner.update(role: "admin")).to be(true)
      expect(owner.destroy).to be_truthy
    end

    it "does not stop deleting the whole account" do
      owner
      expect { owner.account.destroy! }.to change(Membership, :count).by(-1)
    end
  end
end
