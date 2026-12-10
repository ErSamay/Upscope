# A free label on monitors (spec 025). Names are lowercase from a safe character set, so "Critical " and "critical"
# are the same tag. A new tag gets a color from its name's hash, so the same name looks the same everywhere.
# == Schema Information
#
# Table name: tags
# Database name: primary
#
#  id         :bigint           not null, primary key
#  color      :string           not null
#  name       :string(30)       not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#
# Indexes
#
#  index_tags_on_account_id_and_name  (account_id,name) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
class Tag < ApplicationRecord
  COLORS = %w[gray red amber green blue indigo pink].freeze
  NAME_FORMAT = /\A[a-z0-9\-_. ]+\z/
  NAME_MAX = 30

  belongs_to :account
  has_many :taggings, dependent: :delete_all
  has_many :checks, through: :taggings

  normalizes :name, with: -> { it.squish.downcase }

  before_validation :pick_color, on: :create

  validates :name, presence: true, length: { maximum: NAME_MAX }, format: { with: NAME_FORMAT, allow_blank: true }
  validates :name, uniqueness: { scope: :account_id }
  validates :color, inclusion: { in: COLORS }

  scope :ordered, -> { order(:name) }

  def self.color_for(name) = COLORS[Zlib.crc32(name.to_s) % COLORS.size]

  private

  def pick_color
    self.color = self.class.color_for(name) if color.blank?
  end
end
