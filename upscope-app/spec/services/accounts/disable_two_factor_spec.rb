require "rails_helper"

RSpec.describe Accounts::DisableTwoFactor do
  let(:user) { create(:user, :two_factor) }

  it "needs the password and a code" do
    expect(described_class.new(user: user, password: "wrong", code: user.current_otp).call).to eq(:password)
    expect(described_class.new(user: user, password: "password123", code: "000000").call).to eq(:code)
    expect(user.reload.otp_required_for_login).to be(true)
  end

  it "turns 2FA off with a backup code" do
    code = user.generate_otp_backup_codes!.first
    user.save!

    expect(described_class.new(user: user, password: "password123", code: code.upcase).call).to be_nil
    expect(user.reload).to have_attributes(otp_required_for_login: false, otp_secret: nil, otp_backup_codes: nil)
  end
end
