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
FactoryBot.define do
  factory :invitation do
    account
    sequence(:email) { |n| "invitee#{n}@example.org" }
    role { "member" }
    token_digest { Invitation.digest(SecureRandom.hex(8)) }
    expires_at { 7.days.from_now }

    # The raw token, to open the link in a spec: create(:invitation).tap { ... } is not enough, so set it here.
    transient do
      raw_token { nil }
    end

    after(:build) do |invitation, evaluator|
      invitation.token_digest = Invitation.digest(evaluator.raw_token) if evaluator.raw_token
    end
  end
end
