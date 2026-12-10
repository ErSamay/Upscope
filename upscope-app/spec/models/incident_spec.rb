require "rails_helper"

# == Schema Information
#
# Table name: incidents
# Database name: primary
#
#  id             :bigint           not null, primary key
#  cause_code     :string           not null
#  cause_message  :string
#  details        :jsonb            not null
#  resolution     :string
#  resolved_at    :datetime
#  started_at     :datetime         not null
#  status_code    :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  account_id     :bigint           not null
#  alert_storm_id :bigint
#  check_id       :bigint           not null
#
# Indexes
#
#  index_incidents_on_account_id_and_started_at  (account_id,started_at DESC)
#  index_incidents_on_alert_storm_id             (alert_storm_id)
#  index_incidents_on_check_id_and_started_at    (check_id,started_at DESC)
#  index_incidents_one_open_per_check            (check_id) UNIQUE WHERE (resolved_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (alert_storm_id => alert_storms.id) ON DELETE => nullify
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
RSpec.describe Incident, type: :model do
  let(:check) { create(:check) }

  describe "validations" do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:check) }
    it { is_expected.to validate_presence_of(:started_at) }
    it { is_expected.to validate_presence_of(:cause_code) }
    it { is_expected.to validate_length_of(:cause_message).is_at_most(500) }

    it "needs a resolution when resolved" do
      incident = build(:incident, check: check, resolved_at: Time.current, resolution: nil)

      expect(incident).not_to be_valid
      expect(incident.errors[:resolution]).to be_present
    end

    it "rejects an unknown resolution" do
      expect(build(:incident, :resolved, check: check, resolution: "deleted")).not_to be_valid
    end
  end

  describe "database rules" do
    it "rejects a second open incident for the same check" do
      create(:incident, check: check)

      expect { create(:incident, check: check) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows a new open incident after the last one resolved" do
      create(:incident, :resolved, check: check)

      expect { create(:incident, check: check) }.to change(described_class, :count).by(1)
    end

    it "rejects resolved_at before started_at" do
      incident = create(:incident, check: check)

      expect { incident.update_columns(resolved_at: incident.started_at - 1.second, resolution: "recovered") }
        .to raise_error(ActiveRecord::StatementInvalid, /incidents_resolved_after_started/)
    end

    it "is removed with its check, events included" do
      incident = create(:incident, check: check)
      create(:incident_event, incident: incident)

      expect { check.destroy! }.to change(described_class, :count).by(-1).and change(IncidentEvent, :count).by(-1)
    end
  end

  describe "scopes" do
    it "splits ongoing and resolved, newest first" do
      older = create(:incident, :resolved, check: check, started_at: 2.hours.ago, resolved_at: 1.hour.ago)
      newer = create(:incident, check: check, started_at: 5.minutes.ago)

      expect(described_class.ongoing).to eq([ newer ])
      expect(described_class.resolved).to eq([ older ])
      expect(described_class.recent_first).to eq([ newer, older ])
    end

    describe ".overlapping" do
      let(:range) { Time.utc(2026, 12, 1)...Time.utc(2026, 12, 2) }

      def incident(started, resolved)
        create(:incident, check: create(:check), started_at: started, resolved_at: resolved,
                          resolution: resolved && "recovered")
      end

      it "includes incidents that touch the range and excludes the boundaries" do
        inside = incident(Time.utc(2026, 12, 1, 10), Time.utc(2026, 12, 1, 11))
        across_start = incident(Time.utc(2026, 11, 30, 23), Time.utc(2026, 12, 1, 1))
        still_open = incident(Time.utc(2026, 11, 20), nil)
        incident(Time.utc(2026, 11, 30, 20), Time.utc(2026, 12, 1)) # ends exactly at the start
        incident(Time.utc(2026, 12, 2), Time.utc(2026, 12, 2, 1)) # starts exactly at the end

        expect(described_class.overlapping(range)).to contain_exactly(inside, across_start, still_open)
      end
    end
  end

  describe "#duration_seconds" do
    it "runs until now while ongoing and until resolved_at after" do
      freeze_time do
        ongoing = build(:incident, started_at: 90.seconds.ago)
        resolved = build(:incident, :resolved, started_at: 1.hour.ago, resolved_at: 30.minutes.ago)

        expect(ongoing.duration_seconds).to eq(90)
        expect(ongoing.duration_seconds(now: 10.minutes.from_now)).to eq(690)
        expect(resolved.duration_seconds).to eq(1800)
        expect(ongoing).to be_ongoing
        expect(resolved).not_to be_ongoing
      end
    end
  end
end
