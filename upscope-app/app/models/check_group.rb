# A monitor group (spec 025), like a folder: each monitor is in at most one. Deleting a group leaves its monitors
# ungrouped (the foreign key nullifies them too).
class CheckGroup < ApplicationRecord
  belongs_to :account
  has_many :checks, dependent: :nullify

  normalizes :name, with: -> { it.squish }

  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :position, numericality: { only_integer: true, in: 0..10_000 }

  scope :ordered, -> { order(:position, Arel.sql("lower(name)"), :id) }
end
