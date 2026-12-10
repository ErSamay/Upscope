require "rails_helper"

# == Schema Information
#
# Table name: check_alert_channels
# Database name: primary
#
#  id               :bigint           not null, primary key
#  delay_minutes    :integer          default(0), not null
#  repeat_minutes   :integer          default(0), not null
#  created_at       :datetime         not null
#  alert_channel_id :bigint           not null
#  check_id         :bigint           not null
#
# Indexes
#
#  index_check_alert_channels_on_alert_channel_id               (alert_channel_id)
#  index_check_alert_channels_on_check_id_and_alert_channel_id  (check_id,alert_channel_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (alert_channel_id => alert_channels.id) ON DELETE => cascade
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
RSpec.describe CheckAlertChannel, type: :model do
  it "links a check to a channel of the same account" do
    expect(build(:check_alert_channel)).to be_valid
  end

  it "rejects a channel of another account" do
    link = build(:check_alert_channel, check: create(:check))

    expect(link).not_to be_valid
    expect(link.errors[:alert_channel]).to be_present
  end

  it "rejects the same pair twice" do
    link = create(:check_alert_channel)
    duplicate = build(:check_alert_channel, check: link.check, alert_channel: link.alert_channel)

    expect(duplicate).not_to be_valid
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "goes away with its check" do
    link = create(:check_alert_channel)

    expect { link.check.destroy! }.to change(described_class, :count).by(-1)
  end
  describe "rules (spec 019)" do
    it "defaults to immediately and never, and allows only listed values" do
      link = create(:check_alert_channel)

      expect(link).to have_attributes(delay_minutes: 0, repeat_minutes: 0)
      expect(link.tap { it.delay_minutes = 7 }).not_to be_valid
      expect(link.tap { it.delay_minutes = 60; it.repeat_minutes = 45 }).not_to be_valid
      expect(link.tap { it.repeat_minutes = 1440 }).to be_valid
    end
  end
end
