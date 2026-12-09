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
FactoryBot.define do
  factory :incident_event do
    incident
    kind { "opened" }
    occurred_at { Time.current }
    data { { cause_code: "timeout" } }
  end
end
