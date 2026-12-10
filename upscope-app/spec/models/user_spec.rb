require "rails_helper"

# == Schema Information
#
# Table name: users
# Database name: primary
#
#  id                       :bigint           not null, primary key
#  confirmation_sent_at     :datetime
#  confirmation_token       :string
#  confirmed_at             :datetime
#  consumed_timestep        :integer
#  email                    :string           default(""), not null
#  encrypted_password       :string           default(""), not null
#  failed_attempts          :integer          default(0), not null
#  locked_at                :datetime
#  monthly_report_enabled   :boolean          default(TRUE), not null
#  name                     :string           not null
#  otp_backup_codes         :string           is an Array
#  otp_required_for_login   :boolean          default(FALSE), not null
#  otp_secret               :string
#  remember_created_at      :datetime
#  report_unsubscribe_token :string
#  reset_password_sent_at   :datetime
#  reset_password_token     :string
#  timezone                 :string           default("Etc/UTC"), not null
#  two_factor_enabled_at    :datetime
#  unconfirmed_email        :string
#  unlock_token             :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
# Indexes
#
#  index_users_on_confirmation_token        (confirmation_token) UNIQUE
#  index_users_on_email                     (email) UNIQUE
#  index_users_on_report_unsubscribe_token  (report_unsubscribe_token) UNIQUE
#  index_users_on_reset_password_token      (reset_password_token) UNIQUE
#  index_users_on_unlock_token              (unlock_token) UNIQUE
#
RSpec.describe User, type: :model do
  subject { build(:user) }

  it { is_expected.to have_many(:memberships).dependent(:destroy) }
  it { is_expected.to have_many(:accounts).through(:memberships) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_length_of(:name).is_at_most(100) }
  it { is_expected.to validate_length_of(:password).is_at_least(8).is_at_most(128) }

  it "uses the Devise modules from spec 002, with two-factor in place of database_authenticatable (spec 027)" do
    expect(described_class.devise_modules).to include(
      :two_factor_authenticatable, :two_factor_backupable, :registerable, :recoverable, :rememberable,
      :validatable, :confirmable, :lockable
    )
    expect(described_class.devise_modules).not_to include(:database_authenticatable)
  end

  it "stores the 2FA secret encrypted and makes 10 backup codes (spec 027)" do
    user = create(:user, otp_secret: "JBSWY3DPEHPK3PXP")

    raw = described_class.connection.select_value("SELECT otp_secret FROM users WHERE id = #{user.id}")
    expect(raw).not_to include("JBSWY3DPEHPK3PXP")
    expect(user.reload.otp_secret).to eq("JBSWY3DPEHPK3PXP")
    codes = user.generate_otp_backup_codes!
    expect(codes.size).to eq(10)
    expect(codes).to all(match(/\A\h{10}\z/))
    expect(user.otp_backup_codes).not_to include(codes.first)
  end

  it "sets the user-only Devise options" do
    expect(described_class.maximum_attempts).to eq(10)
    expect(described_class.unlock_in).to eq(1.hour)
    expect(described_class.unlock_strategy).to eq(:both)
    expect(described_class.confirm_within).to eq(3.days)
    expect(described_class.allow_unconfirmed_access_for).to eq(0.days)
    expect(described_class.remember_for).to eq(2.weeks)
  end

  it "does not change AdminUser" do
    expect(AdminUser.devise_modules).not_to include(:confirmable, :lockable)
  end

  it "stores the email lowercase and stripped" do
    user = create(:user, email: "  Jane@Example.COM ")
    expect(user.email).to eq("jane@example.com")
  end

  it "rejects an unknown timezone" do
    subject.timezone = "Mars/Base"
    expect(subject).not_to be_valid
  end
end
