# A key for the public API (spec 030). Only the SHA-256 digest of the key is stored; the raw key is shown once.
# The key has about 190 bits of randomness, so an unsalted digest is safe and gives a one-query lookup.
# == Schema Information
#
# Table name: api_keys
# Database name: primary
#
#  id            :bigint           not null, primary key
#  access        :string           default("read"), not null
#  last_used_at  :datetime
#  name          :string(100)      not null
#  revoked_at    :datetime
#  token_digest  :string           not null
#  token_prefix  :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint           not null
#  created_by_id :bigint
#
# Indexes
#
#  index_api_keys_on_account_id     (account_id)
#  index_api_keys_on_created_by_id  (created_by_id)
#  index_api_keys_on_token_digest   (token_digest) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (created_by_id => users.id) ON DELETE => nullify
#
class ApiKey < ApplicationRecord
  MAX_ACTIVE = 20
  PREFIX_LENGTH = 16

  belongs_to :account
  belongs_to :created_by, class_name: "User", optional: true

  enum :access, { read: "read", write: "write" }, validate: true

  scope :active, -> { where(revoked_at: nil) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  validates :name, presence: true, length: { maximum: 100 }
  validate :active_key_limit, on: :create

  normalizes :name, with: -> { it.strip }

  # Returns [api_key, raw_key]. The api_key is unsaved when invalid.
  def self.generate(account:, name:, access:, created_by:)
    raw = "#{key_prefix}#{SecureRandom.base58(32)}"
    key = account.api_keys.new(name: name, access: access.presence_in(accesses.keys) || "read", created_by: created_by,
                               token_digest: digest(raw), token_prefix: raw.first(PREFIX_LENGTH))
    key.save
    [ key, raw ]
  end

  def self.key_prefix
    Rails.env.production? ? "ups_live_" : "ups_test_"
  end

  def self.digest(raw)
    OpenSSL::Digest::SHA256.hexdigest(raw)
  end

  def revoked?
    revoked_at.present?
  end

  def revoke!(now: Time.current)
    update!(revoked_at: now) unless revoked?
  end

  # One write per minute at most, not one per request.
  def touch_last_used!(now: Time.current)
    return if last_used_at && last_used_at > now - 1.minute

    update_column(:last_used_at, now)
  end

  private

  def active_key_limit
    return if account.nil?

    errors.add(:base, :too_many, count: MAX_ACTIVE) if account.api_keys.active.count >= MAX_ACTIVE
  end
end
