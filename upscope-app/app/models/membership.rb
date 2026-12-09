# Links a user to an account with a role (spec 000 section 5).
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
class Membership < ApplicationRecord
  belongs_to :account
  belongs_to :user
  # The database cascades it when the membership goes (spec 007).
  has_one :email_alert_channel, -> { email }, class_name: "AlertChannel", inverse_of: :membership # rubocop:disable Rails/HasManyOrHasOneDependent

  enum :role, { owner: "owner", admin: "admin", member: "member", notify_only: "notify_only" }, validate: true

  validates :user_id, uniqueness: { scope: :account_id }
end
