require "rails_helper"

# == Schema Information
#
# Table name: accounts
# Database name: primary
#
#  id                       :bigint           not null, primary key
#  name                     :string           not null
#  plan_key                 :string           default("free"), not null
#  storm_protection_enabled :boolean          default(FALSE), not null
#  storm_threshold_type     :string           default("count"), not null
#  storm_threshold_value    :integer          default(5), not null
#  storm_window_seconds     :integer          default(300), not null
#  timezone                 :string           default("Etc/UTC"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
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
  describe "alert storm settings (spec 020)" do
    it "defaults to off, 5 monitors and 5 minutes" do
      expect(described_class.new).to have_attributes(storm_protection_enabled: false, storm_threshold_type: "count",
                                                     storm_threshold_value: 5, storm_window_seconds: 300)
    end

    it "checks the threshold range of each type and the window steps" do
      account = build(:account)

      expect(account.tap { it.storm_threshold_value = 1 }).not_to be_valid
      expect(account.tap { it.storm_threshold_value = 1001 }).not_to be_valid
      expect(account.tap { it.storm_threshold_value = 1000 }).to be_valid
      expect(account.tap { it.storm_threshold_type = "percent"; it.storm_threshold_value = 101 }).not_to be_valid
      expect(account.tap { it.storm_threshold_value = 1 }).to be_valid
      expect(account.tap { it.storm_threshold_type = "share" }).not_to be_valid
      account.storm_threshold_type = "count"
      account.storm_threshold_value = 5
      expect(account.tap { it.storm_window_seconds = 90 }).not_to be_valid
      expect(account.tap { it.storm_window_seconds = 900 }).to be_valid
      expect(account.tap { it.storm_window_seconds = 960 }).not_to be_valid
    end

    it "turns a percent into a count, rounded up and at least 2" do
      account = build(:account, storm_threshold_type: "percent", storm_threshold_value: 10)

      expect(account.storm_threshold_for(12)).to eq(2)
      expect(account.storm_threshold_for(3)).to eq(2)
      expect(account.storm_threshold_for(45)).to eq(5)
      expect(build(:account, storm_threshold_value: 7).storm_threshold_for(500)).to eq(7)
    end
  end
end
