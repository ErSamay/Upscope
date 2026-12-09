# == Schema Information
#
# Table name: checks
# Database name: primary
#
#  id                    :bigint           not null, primary key
#  consecutive_failures  :integer          default(0), not null
#  first_failure_at      :datetime
#  interval_seconds      :integer          default(300), not null
#  kind                  :string           default("http"), not null
#  last_checked_at       :datetime
#  last_response_time_ms :integer
#  name                  :string           not null
#  next_check_at         :datetime
#  settings              :jsonb            not null
#  status                :string           default("pending"), not null
#  status_changed_at     :datetime
#  target                :string           not null
#  timeout_seconds       :integer          default(30), not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  account_id            :bigint           not null
#
# Indexes
#
#  index_checks_on_account_id_and_name    (account_id, lower((name)::text))
#  index_checks_on_account_id_and_status  (account_id,status)
#  index_checks_on_next_check_at_active   (next_check_at) WHERE ((status)::text <> ALL ((ARRAY['paused'::character varying, 'maintenance'::character varying])::text[]))
#  index_checks_on_search                 ((((lower((name)::text) || ' '::text) || lower((target)::text))) gin_trgm_ops) USING gin
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#
FactoryBot.define do
  factory :check do
    account
    sequence(:target) { |n| "https://site-#{n}.example.com" }
    interval_seconds { 300 }
    timeout_seconds { 30 }
    next_check_at { Time.current }
  end
end
