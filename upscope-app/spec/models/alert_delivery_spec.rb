require "rails_helper"

# == Schema Information
#
# Table name: alert_deliveries
# Database name: primary
#
#  id                 :bigint           not null, primary key
#  attempts           :integer          default(0), not null
#  deliver_after      :datetime
#  error_message      :string
#  event              :string           not null
#  sent_at            :datetime
#  sequence           :integer          default(0), not null
#  status             :string           default("pending"), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  alert_channel_id   :bigint           not null
#  alert_storm_id     :bigint
#  expiry_reminder_id :bigint
#  incident_id        :bigint
#
# Indexes
#
#  index_alert_deliveries_on_account_id_and_created_at  (account_id,created_at DESC)
#  index_alert_deliveries_on_alert_channel_id           (alert_channel_id)
#  index_alert_deliveries_on_expiry_reminder_id         (expiry_reminder_id)
#  index_alert_deliveries_reminder_uniqueness           (expiry_reminder_id,alert_channel_id) UNIQUE WHERE (expiry_reminder_id IS NOT NULL)
#  index_alert_deliveries_storm_uniqueness              (alert_storm_id,alert_channel_id,event) UNIQUE WHERE (alert_storm_id IS NOT NULL)
#  index_alert_deliveries_uniqueness                    (incident_id,alert_channel_id,event,sequence) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (alert_channel_id => alert_channels.id) ON DELETE => cascade
#  fk_rails_...  (alert_storm_id => alert_storms.id) ON DELETE => cascade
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
  describe "source (specs 015 and 020)" do
    it "needs exactly one of incident, expiry reminder and alert storm" do
      reminder = create(:expiry_reminder)
      channel = create(:alert_channel, membership: create(:membership, account: reminder.account))

      expect(build(:alert_delivery, incident: nil, expiry_reminder: reminder, account: reminder.account, alert_channel: channel,
                                    event: "ssl_expiry")).to be_valid
      expect(build(:alert_delivery, incident: nil, expiry_reminder: nil, account: reminder.account, alert_channel: channel)).not_to be_valid
      both = build(:alert_delivery, expiry_reminder: reminder)
      expect(both).not_to be_valid
      expect(both.errors[:base]).to eq([ "must belong to exactly one incident, expiry reminder or alert storm" ])
      storm = create(:alert_storm, account: reminder.account)
      expect(build(:alert_delivery, incident: nil, alert_storm: storm, account: reminder.account, alert_channel: channel,
                                    event: "storm_started")).to be_valid
    end

    it "is enforced by the database" do
      delivery = create(:alert_delivery)
      storm = create(:alert_storm, account: delivery.account)

      [ { incident_id: nil }, { alert_storm_id: storm.id } ].each do |change|
        expect { AlertDelivery.transaction(requires_new: true) { delivery.update_columns(change) } }
          .to raise_error(ActiveRecord::StatementInvalid, /alert_deliveries_one_of_three_sources/)
      end
    end

    it "returns the source" do
      delivery = create(:alert_delivery)

      expect(delivery.source).to eq(delivery.incident)
    end
  end
end
