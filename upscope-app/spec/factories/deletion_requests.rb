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
FactoryBot.define do
  factory :deletion_request do
    user
    token_digest { DeletionRequest.digest(raw_token) }
    expires_at { 1.hour.from_now }

    transient do
      raw_token { SecureRandom.hex(8) }
    end
  end
end
