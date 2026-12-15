require "rails_helper"

RSpec.describe Api::Authenticator do
  let(:raw) { "ups_test_#{SecureRandom.base58(32)}" }
  let!(:key) { create(:api_key, raw_key: raw) }

  it "finds an active key from a Bearer header" do
    expect(described_class.new("Bearer #{raw}").call).to eq(key)
    expect(described_class.new("bearer #{raw}").call).to eq(key)
  end

  it "returns nil for revoked, unknown, malformed and non-Bearer values" do
    expect(described_class.new("Bearer ups_test_#{SecureRandom.base58(32)}").call).to be_nil
    expect(described_class.new("Bearer not-a-key").call).to be_nil
    expect(described_class.new("Basic #{Base64.strict_encode64("user:#{raw}")}").call).to be_nil
    expect(described_class.new(nil).call).to be_nil
    expect(described_class.new("Bearer").call).to be_nil

    key.update!(revoked_at: Time.current)
    expect(described_class.new("Bearer #{raw}").call).to be_nil
  end
end
