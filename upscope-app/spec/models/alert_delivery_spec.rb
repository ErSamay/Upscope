require "rails_helper"

# == Schema Information
#
# Table name: alert_deliveries
# Database name: primary
#
#  id                 :bigint           not null, primary key
#  attempts           :integer          default(0), not null
#  error_message      :string
#  event              :string           not null
#  sent_at            :datetime
#  sequence           :integer          default(0), not null
#  status             :string           default("pending"), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  alert_channel_id   :bigint           not null
#  expiry_reminder_id :bigint
#  incident_id        :bigint
#
# Indexes
#
#  index_alert_deliveries_on_account_id_and_created_at  (account_id,created_at DESC)
#  index_alert_deliveries_on_alert_channel_id           (alert_channel_id)
#  index_alert_deliveries_on_expiry_reminder_id         (expiry_reminder_id)
#  index_alert_deliveries_reminder_uniqueness           (expiry_reminder_id,alert_channel_id) UNIQUE WHERE (expiry_reminder_id IS NOT NULL)
#  index_alert_deliveries_uniqueness                    (incident_id,alert_channel_id,event,sequence) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (alert_channel_id => alert_channels.id) ON DELETE => cascade
#  fk_rails_...  (expiry_reminder_id => expiry_reminders.id) ON DELETE => cascade
#  fk_rails_...  (incident_id => incidents.id) ON DELETE => cascade
#
RSpec.describe AlertDelivery, type: :model do
  it "starts pending at sequence 0" do
    expect(create(:alert_delivery)).to have_attributes(status: "pending", sequence: 0, attempts: 0)
  end

  it "accepts known events and statuses only" do
    expect(build(:alert_delivery, event: "sideways")).not_to be_valid
    expect(build(:alert_delivery, status: "lost")).not_to be_valid
    expect(build(:alert_delivery, event: "up", status: "skipped")).to be_valid
  end

  it "allows one row per incident, channel, event and sequence" do
    first = create(:alert_delivery)
    attrs = first.attributes.slice("account_id", "incident_id", "alert_channel_id", "event", "sequence")

    expect { described_class.create!(attrs) }.to raise_error(ActiveRecord::RecordNotUnique)
    expect { described_class.create!(attrs.merge("event" => "up")) }.to change(described_class, :count).by(1)
    expect { described_class.create!(attrs.merge("sequence" => 1)) }.to change(described_class, :count).by(1)
  end
  describe "source (spec 015)" do
    it "needs exactly one of incident and expiry reminder" do
      reminder = create(:expiry_reminder)
      channel = create(:alert_channel, membership: create(:membership, account: reminder.account))

      expect(build(:alert_delivery, incident: nil, expiry_reminder: reminder, account: reminder.account, alert_channel: channel,
                                    event: "ssl_expiry")).to be_valid
      expect(build(:alert_delivery, incident: nil, expiry_reminder: nil, account: reminder.account, alert_channel: channel)).not_to be_valid
      both = build(:alert_delivery, expiry_reminder: reminder)
      expect(both).not_to be_valid
      expect(both.errors[:base]).to eq([ "must belong to an incident or an expiry reminder, not both" ])
    end

    it "is enforced by the database" do
      delivery = create(:alert_delivery)

      expect { delivery.update_columns(incident_id: nil) }.to raise_error(ActiveRecord::StatementInvalid, /alert_deliveries_one_source/)
    end

    it "returns the source" do
      delivery = create(:alert_delivery)

      expect(delivery.source).to eq(delivery.incident)
    end
  end
end
