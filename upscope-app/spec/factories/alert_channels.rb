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
FactoryBot.define do
  factory :alert_channel do
    membership
    account { membership.account }
    kind { "email" }
    name { membership.user.email }
  end
end
