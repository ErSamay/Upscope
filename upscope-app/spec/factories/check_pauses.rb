# == Schema Information
#
# Table name: check_pauses
# Database name: primary
#
#  id         :bigint           not null, primary key
#  ended_at   :datetime
#  reason     :string           default("user"), not null
#  started_at :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  check_id   :bigint           not null
#
# Indexes
#
#  index_check_pauses_on_check_id_and_started_at  (check_id,started_at)
#  index_check_pauses_one_open_per_check          (check_id) UNIQUE WHERE (ended_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :check_pause do
    check
    started_at { 1.hour.ago }
  end
end
