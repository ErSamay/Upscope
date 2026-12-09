# One expiry threshold reached for a check (spec 015). dispatched is false for a threshold that was skipped
# because a smaller one was due at the same time. The database cascades rows when the check goes.
# == Schema Information
#
# Table name: expiry_reminders
# Database name: primary
#
#  id          :bigint           not null, primary key
#  days_before :integer          not null
#  dispatched  :boolean          not null
#  expires_at  :datetime         not null
#  kind        :string           not null
#  created_at  :datetime         not null
#  account_id  :bigint           not null
#  check_id    :bigint           not null
#
# Indexes
#
#  index_expiry_reminders_on_account_id  (account_id)
#  index_expiry_reminders_uniqueness     (check_id,kind,expires_at,days_before) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (check_id => checks.id) ON DELETE => cascade
#
class ExpiryReminder < ApplicationRecord
  THRESHOLDS = [ 30, 14, 7, 3, 1 ].freeze

  belongs_to :account
  belongs_to :check
  has_many :alert_deliveries # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them

  enum :kind, { ssl: "ssl", domain: "domain" }, validate: true

  validates :expires_at, presence: true
  validates :days_before, inclusion: { in: THRESHOLDS }

  # The alert event of this reminder: ssl_expiry or domain_expiry.
  def event
    "#{kind}_expiry"
  end
end
