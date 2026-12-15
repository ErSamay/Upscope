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
FactoryBot.define do
  factory :api_key do
    account
    sequence(:name) { |n| "Key #{n}" }
    access { "write" }
    transient do
      raw_key { "ups_test_#{SecureRandom.base58(32)}" }
    end
    token_digest { ApiKey.digest(raw_key) }
    token_prefix { raw_key.first(ApiKey::PREFIX_LENGTH) }

    trait :read do
      access { "read" }
    end
  end
end
