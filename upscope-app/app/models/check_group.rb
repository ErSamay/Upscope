# A monitor group (spec 025), like a folder: each monitor is in at most one. Deleting a group leaves its monitors
# ungrouped (the foreign key nullifies them too).
# == Schema Information
#
# Table name: check_groups
# Database name: primary
#
#  id         :bigint           not null, primary key
#  name       :string(100)      not null
#  position   :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#
# Indexes
#
#  index_check_groups_on_account_and_lower_name  (account_id, lower((name)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
class CheckGroup < ApplicationRecord
  belongs_to :account
  has_many :checks, dependent: :nullify

  normalizes :name, with: -> { it.squish }

  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :position, numericality: { only_integer: true, in: 0..10_000 }

  scope :ordered, -> { order(:position, Arel.sql("lower(name)"), :id) }
end
