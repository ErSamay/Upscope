require "rails_helper"

# == Schema Information
#
# Table name: incident_events
# Database name: primary
#
#  id          :bigint           not null, primary key
#  data        :jsonb            not null
#  kind        :string           not null
#  occurred_at :datetime         not null
#  created_at  :datetime         not null
#  incident_id :bigint           not null
#
# Indexes
#
#  index_incident_events_on_incident_id_and_occurred_at  (incident_id,occurred_at DESC)
#
# Foreign Keys
#
#  fk_rails_...  (incident_id => incidents.id) ON DELETE => cascade
#
RSpec.describe IncidentEvent, type: :model do
  it { is_expected.to belong_to(:incident) }
  it { is_expected.to validate_presence_of(:occurred_at) }

  it "accepts the known kinds only" do
    expect(build(:incident_event, kind: "resolved")).to be_valid
    expect(build(:incident_event, kind: "exploded")).not_to be_valid
  end

  it "orders newest first" do
    incident = create(:incident)
    first = create(:incident_event, incident: incident, occurred_at: 2.minutes.ago)
    second = create(:incident_event, incident: incident, kind: "resolved", occurred_at: 1.minute.ago)

    expect(incident.events.newest_first).to eq([ second, first ])
  end

  it "has no updated_at" do
    expect(described_class.column_names).to include("created_at")
    expect(described_class.column_names).not_to include("updated_at")
  end
end
