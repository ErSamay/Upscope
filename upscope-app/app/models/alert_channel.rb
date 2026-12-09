# Where alerts go (spec 007). Email channels belong to one member of the account: Upscope never emails
# free-form addresses. Spec 017 adds other kinds.
# == Schema Information
#
# Table name: alert_channels
# Database name: primary
#
#  id            :bigint           not null, primary key
#  config        :jsonb            not null
#  kind          :string           not null
#  name          :string           not null
#  notify_down   :boolean          default(TRUE), not null
#  notify_expiry :boolean          default(TRUE), not null
#  notify_up     :boolean          default(TRUE), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  membership_id :bigint
#
# Indexes
#
#  index_alert_channels_on_account_id             (account_id)
#  index_alert_channels_one_email_per_membership  (membership_id) UNIQUE WHERE ((kind)::text = 'email'::text)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (membership_id => memberships.id) ON DELETE => cascade
#
class AlertChannel < ApplicationRecord
  belongs_to :account
  belongs_to :membership, optional: true
  has_many :check_alert_channels, dependent: :delete_all
  has_many :checks, through: :check_alert_channels
  has_many :alert_deliveries # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them

  enum :kind, { email: "email" }, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validates :membership, presence: true, if: :email?

  scope :ordered, -> { order(:name, :id) }

  # event is down, up, ssl_expiry or domain_expiry (spec 015).
  def wants?(event)
    case event.to_s
    when "down" then notify_down
    when "up" then notify_up
    when "ssl_expiry", "domain_expiry" then notify_expiry
    else raise ArgumentError, "Unknown alert event: #{event}"
    end
  end

  # The member's current address, which may differ from name after an email change.
  def email_address
    membership&.user&.email
  end
end
