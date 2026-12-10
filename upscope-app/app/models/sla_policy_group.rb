# A check group covered by an SLA policy (spec 029).
# == Schema Information
#
# Table name: sla_policy_groups
# Database name: primary
#
#  id             :bigint           not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  check_group_id :bigint           not null
#  sla_policy_id  :bigint           not null
#
# Indexes
#
#  index_sla_policy_groups_on_check_group_id                    (check_group_id)
#  index_sla_policy_groups_on_sla_policy_id_and_check_group_id  (sla_policy_id,check_group_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (check_group_id => check_groups.id) ON DELETE => cascade
#  fk_rails_...  (sla_policy_id => sla_policies.id) ON DELETE => cascade
#
class SlaPolicyGroup < ApplicationRecord
  belongs_to :sla_policy
  belongs_to :check_group
end
