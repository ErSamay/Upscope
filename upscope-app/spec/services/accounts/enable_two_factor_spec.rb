require "rails_helper"

RSpec.describe Accounts::EnableTwoFactor do
  let(:user) { create(:user) }
  let(:secret) { User.generate_otp_secret }

  it "turns 2FA on with a correct code and returns 10 backup codes" do
    codes = described_class.new(user: user, secret: secret, code: ROTP::TOTP.new(secret).now).call

    expect(codes.size).to eq(10)
    expect(user.reload).to have_attributes(otp_secret: secret, otp_required_for_login: true)
    expect(user.two_factor_enabled_at).to be_present
    expect(user.invalidate_otp_backup_code!(codes.first)).to be(true)
  end

  it "refuses a wrong code and leaves 2FA off" do
    expect(described_class.new(user: user, secret: secret, code: "000000").call).to be_nil
    expect(user.reload.otp_required_for_login).to be(false)
  end
end
