# == Schema Information
#
# Table name: alert_channels
# Database name: primary
#
#  id                   :bigint           not null, primary key
#  config               :jsonb            not null
#  disabled_at          :datetime
#  disabled_reason      :string(255)
#  kind                 :string           not null
#  link_code            :string
#  link_code_expires_at :datetime
#  name                 :string           not null
#  notify_down          :boolean          default(TRUE), not null
#  notify_expiry        :boolean          default(TRUE), not null
#  notify_up            :boolean          default(TRUE), not null
#  secret_config        :text
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  membership_id        :bigint
#
# Indexes
#
#  index_alert_channels_on_account_id             (account_id)
#  index_alert_channels_on_link_code              (link_code) UNIQUE WHERE (link_code IS NOT NULL)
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

    # Chat channels (spec 017) belong to the account, not a member.
    trait :chat do
      membership { nil }
      account
    end

    trait :slack do
      chat
      kind { "slack" }
      name { "Ops Slack" }
      secret { { webhook_url: "https://hooks.slack.com/services/T0001/B0002/abcdefWXYZ" } }
    end

    trait :discord do
      chat
      kind { "discord" }
      name { "Ops Discord" }
      secret { { webhook_url: "https://discord.com/api/webhooks/123/tokenWXYZ" } }
    end

    trait :teams do
      chat
      kind { "teams" }
      name { "Ops Teams" }
      secret { { webhook_url: "https://prod-01.westus.logic.azure.com/workflows/abc/triggers/manual/paths/invoke?sig=WXYZ" } }
    end

    trait :google_chat do
      chat
      kind { "google_chat" }
      name { "Ops Chat" }
      secret { { webhook_url: "https://chat.googleapis.com/v1/spaces/AAA/messages?key=k&token=WXYZ" } }
    end

    trait :telegram do
      chat
      kind { "telegram" }
      name { "Telegram" }
      config { { "chat_id" => -100_123, "chat_title" => "Ops group" } }
    end
  end
end
