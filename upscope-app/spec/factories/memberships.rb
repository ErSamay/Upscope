# == Schema Information
#
# Table name: memberships
# Database name: primary
#
#  id         :bigint           not null, primary key
#  role       :string           default("owner"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_memberships_on_account_id_and_user_id  (account_id,user_id) UNIQUE
#  index_memberships_on_user_id                 (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (user_id => users.id)
#
FactoryBot.define do
  factory :membership do
    account
    user
    role { "owner" }
  end
end
