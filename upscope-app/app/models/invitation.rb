# An emailed invitation to join a workspace with a role (spec 026). Only the SHA-256 digest of the token is stored.
# == Schema Information
#
# Table name: invitations
# Database name: primary
#
#  id            :bigint           not null, primary key
#  accepted_at   :datetime
#  email         :string(254)      not null
#  expires_at    :datetime         not null
#  revoked_at    :datetime
#  role          :string           not null
#  token_digest  :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  invited_by_id :bigint
#
# Indexes
#
#  index_invitations_on_account_id       (account_id)
#  index_invitations_on_invited_by_id    (invited_by_id)
#  index_invitations_on_token_digest     (token_digest) UNIQUE
#  index_invitations_one_open_per_email  (account_id,email) UNIQUE WHERE ((accepted_at IS NULL) AND (revoked_at IS NULL))
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (invited_by_id => users.id) ON DELETE => nullify
#
class Invitation < ApplicationRecord
  include DigestToken

  ROLES = %w[admin member notify_only].freeze
  EMAIL_MAX = 254
  token_valid_for 7.days

  belongs_to :account
  belongs_to :invited_by, class_name: "User", optional: true

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, length: { maximum: EMAIL_MAX }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: ROLES }

  # Not yet accepted or revoked. The unique index allows one per email, expired or not.
  scope :pending, -> { where(accepted_at: nil, revoked_at: nil) }
  scope :open, -> { pending.where(expires_at: Time.current..) }
  scope :expired, -> { pending.where(expires_at: ...Time.current) }

  def usable?
    accepted_at.nil? && revoked_at.nil? && expires_at.future?
  end

  def notify_only?
    role == "notify_only"
  end
end
