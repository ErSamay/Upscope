require "rails_helper"

# == Schema Information
#
# Table name: accounts
# Database name: primary
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  timezone   :string           default("Etc/UTC"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
RSpec.describe Account, type: :model do
  subject { build(:account) }

  it { is_expected.to have_many(:memberships).dependent(:destroy) }
  it { is_expected.to have_many(:users).through(:memberships) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_length_of(:name).is_at_most(100) }

  it "accepts an IANA timezone" do
    subject.timezone = "Asia/Kolkata"
    expect(subject).to be_valid
  end

  it "rejects an unknown timezone" do
    subject.timezone = "Mars/Base"
    expect(subject).not_to be_valid
    expect(subject.errors[:timezone]).to be_present
  end

  it "defaults the timezone to UTC" do
    expect(described_class.new.timezone).to eq("Etc/UTC")
  end
end
