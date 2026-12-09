require "rails_helper"

# == Schema Information
#
# Table name: alert_channels
# Database name: primary
#
#  id            :bigint           not null, primary key
#  config        :jsonb            not null
#  kind          :string           not null
#  name          :string           not null
#  notify_down   :boolean          default(TRUE), not null
#  notify_expiry :boolean          default(TRUE), not null
#  notify_up     :boolean          default(TRUE), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  membership_id :bigint
#
# Indexes
#
#  index_alert_channels_on_account_id             (account_id)
#  index_alert_channels_one_email_per_membership  (membership_id) UNIQUE WHERE ((kind)::text = 'email'::text)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (membership_id => memberships.id) ON DELETE => cascade
#
RSpec.describe AlertChannel, type: :model do
  let(:channel) { create(:alert_channel) }

  it { is_expected.to belong_to(:account) }
  it { is_expected.to belong_to(:membership).optional }
  it { is_expected.to validate_presence_of(:name) }

  it "needs a membership for email" do
    channel = build(:alert_channel, membership: nil, account: create(:account), name: "x@example.com")

    expect(channel).not_to be_valid
    expect(channel.errors[:membership]).to be_present
  end

  it "rejects an unknown kind" do
    expect(build(:alert_channel, kind: "pager")).not_to be_valid
  end

  it "knows which events it wants" do
    channel.update!(notify_up: false)

    expect(channel.wants?(:down)).to be(true)
    expect(channel.wants?("up")).to be(false)
    expect { channel.wants?(:maybe) }.to raise_error(ArgumentError)
  end

  it "uses the member's current email address" do
    channel.membership.user.update_columns(email: "new@example.com")

    expect(channel.reload.email_address).to eq("new@example.com")
  end

  it "allows one email channel per membership" do
    expect { create(:alert_channel, membership: channel.membership) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "goes away with its membership and with its account" do
    channel
    expect { channel.membership.destroy! }.to change(described_class, :count).by(-1)

    other = create(:alert_channel)
    expect { other.account.destroy! }.to change(described_class, :count).by(-1)
  end
end
