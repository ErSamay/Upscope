# == Schema Information
#
# Table name: checks
# Database name: primary
#
#  id                      :bigint           not null, primary key
#  consecutive_failures    :integer          default(0), not null
#  domain_checked_at       :datetime
#  domain_expires_at       :datetime
#  domain_expiry_reminders :boolean          default(TRUE), not null
#  domain_lookup_error     :string
#  domain_lookup_status    :string
#  domain_name             :string
#  first_failure_at        :datetime
#  heartbeat_token         :string
#  interval_seconds        :integer          default(300), not null
#  kind                    :string           default("http"), not null
#  last_checked_at         :datetime
#  last_response_time_ms   :integer
#  name                    :string           not null
#  next_check_at           :datetime
#  secret_settings         :text
#  settings                :jsonb            not null
#  ssl_checked_at          :datetime
#  ssl_expires_at          :datetime
#  ssl_expiry_reminders    :boolean          default(TRUE), not null
#  ssl_issuer              :string
#  ssl_subject             :string
#  status                  :string           default("pending"), not null
#  status_changed_at       :datetime
#  target                  :string
#  timeout_seconds         :integer          default(30), not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :bigint           not null
#  check_group_id          :bigint
#
# Indexes
#
#  index_checks_on_account_id_and_name    (account_id, lower((name)::text))
#  index_checks_on_account_id_and_status  (account_id,status)
#  index_checks_on_check_group_id         (check_group_id)
#  index_checks_on_heartbeat_token        (heartbeat_token) UNIQUE WHERE (heartbeat_token IS NOT NULL)
#  index_checks_on_next_check_at_active   (next_check_at) WHERE ((status)::text <> ALL ((ARRAY['paused'::character varying, 'maintenance'::character varying])::text[]))
#  index_checks_on_search                 ((((lower((name)::text) || ' '::text) || lower((target)::text))) gin_trgm_ops) USING gin
#  index_checks_on_search_null_safe       ((((lower((name)::text) || ' '::text) || lower((COALESCE(target, ''::character varying))::text))) gin_trgm_ops) USING gin
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (check_group_id => check_groups.id) ON DELETE => nullify
#
FactoryBot.define do
  factory :check do
    account
    sequence(:target) { |n| "https://site-#{n}.example.com" }
    interval_seconds { 300 }
    timeout_seconds { 30 }
    next_check_at { Time.current }

    # Spec 014: no target, a token, and waiting for the first ping.
    trait :heartbeat do
      kind { "heartbeat" }
      target { nil }
      sequence(:name) { |n| "Job #{n}" }
      heartbeat_token { Check.generate_heartbeat_token }
      next_check_at { nil }
    end
  end
end
