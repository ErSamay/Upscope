require "rails_helper"

# == Schema Information
#
# Table name: api_keys
# Database name: primary
#
#  id            :bigint           not null, primary key
#  access        :string           default("read"), not null
#  last_used_at  :datetime
#  name          :string(100)      not null
#  revoked_at    :datetime
#  token_digest  :string           not null
#  token_prefix  :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  created_by_id :bigint
#
# Indexes
#
#  index_api_keys_on_account_id     (account_id)
#  index_api_keys_on_created_by_id  (created_by_id)
#  index_api_keys_on_token_digest   (token_digest) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (created_by_id => users.id) ON DELETE => nullify
#
RSpec.describe ApiKey do
  let(:account) { create(:account) }

  it "generates a raw key once and stores only its digest and prefix" do
    key, raw = described_class.generate(account: account, name: "Terraform", access: "write", created_by: nil)

    expect(raw).to match(/\Aups_test_[1-9A-HJ-NP-Za-km-z]{32}\z/)
    expect(key).to be_persisted
    expect(key.token_digest).to eq(OpenSSL::Digest::SHA256.hexdigest(raw))
    expect(key.token_prefix).to eq(raw.first(16))
    expect(key.attributes.values.map(&:to_s)).not_to include(raw)
  end

  it "falls back to read for an unknown access and needs a name" do
    expect(described_class.generate(account: account, name: "x", access: "admin", created_by: nil).first.access).to eq("read")
    expect(described_class.generate(account: account, name: " ", access: "read", created_by: nil).first).not_to be_persisted
  end

  it "allows at most 20 active keys" do
    create_list(:api_key, 19, account: account)
    create(:api_key, account: account, revoked_at: 1.day.ago)

    expect(described_class.generate(account: account, name: "20th", access: "read", created_by: nil).first).to be_persisted
    key = described_class.generate(account: account, name: "21st", access: "read", created_by: nil).first
    expect(key.errors[:base]).to eq([ "You can have at most 20 active keys." ])
  end

  it "scopes active keys and touches last_used_at at most once a minute" do
    key = create(:api_key, account: account)
    revoked = create(:api_key, account: account, revoked_at: Time.current)
    expect(described_class.active).to eq([ key ])
    expect(revoked).to be_revoked

    now = Time.zone.parse("2026-12-10 10:00:00")
    key.touch_last_used!(now: now)
    key.touch_last_used!(now: now + 30.seconds)
    expect(key.reload.last_used_at).to eq(now)
    key.touch_last_used!(now: now + 61.seconds)
    expect(key.reload.last_used_at).to eq(now + 61.seconds)
  end
end
