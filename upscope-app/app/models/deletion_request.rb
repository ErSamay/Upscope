# An emailed confirmation before deleting a user, or a workspace when account is set (spec 027). Valid 1 hour, single use.
# == Schema Information
#
# Table name: deletion_requests
# Database name: primary
#
#  id           :bigint           not null, primary key
#  confirmed_at :datetime
#  expires_at   :datetime         not null
#  token_digest :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  account_id   :bigint
#  user_id      :bigint           not null
#
# Indexes
#
#  index_deletion_requests_on_account_id    (account_id)
#  index_deletion_requests_on_token_digest  (token_digest) UNIQUE
#  index_deletion_requests_on_user_id       (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
class DeletionRequest < ApplicationRecord
  include DigestToken

  token_valid_for 1.hour

  belongs_to :user
  belongs_to :account, optional: true

  def usable?
    confirmed_at.nil? && expires_at.future?
  end

  def workspace?
    account_id.present?
  end
end
