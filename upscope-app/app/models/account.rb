# A workspace. Owns every check, channel and page (spec 000 section 5).
# == Schema Information
#
# Table name: accounts
# Database name: primary
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  timezone   :string           default("Etc/UTC"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Account < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :checks, dependent: :destroy
  has_many :incidents # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  has_many :alert_channels # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them

  validates :name, presence: true, length: { maximum: 100 }
  validates :timezone, timezone: true
end
