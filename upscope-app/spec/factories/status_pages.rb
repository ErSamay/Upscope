# == Schema Information
#
# Table name: status_pages
# Database name: primary
#
#  id                       :bigint           not null, primary key
#  accent_color             :string(7)        default("#5b5bf0"), not null
#  alignment                :string           default("left"), not null
#  custom_domain            :string(253)
#  density                  :string           default("wide"), not null
#  domain_checked_at        :datetime
#  domain_dns_answer        :string(255)
#  domain_failed_checks     :integer          default(0), not null
#  domain_pending_since     :datetime
#  domain_status            :string           default("none"), not null
#  domain_verified_at       :datetime
#  footer_text              :string(200)
#  homepage_url             :string(2048)
#  name                     :string(100)      not null
#  password_digest          :string
#  password_enabled         :boolean          default(FALSE), not null
#  search_indexing          :boolean          default(TRUE), not null
#  show_branding            :boolean          default(TRUE), not null
#  show_groups              :boolean          default(FALSE), not null
#  show_incidents           :boolean          default(TRUE), not null
#  show_uptime              :boolean          default(TRUE), not null
#  slug                     :string(50)       not null
#  subscriber_delay_minutes :integer          default(5), not null
#  subscriptions_enabled    :boolean          default(TRUE), not null
#  theme                    :string           default("system"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint           not null
#
# Indexes
#
#  index_status_pages_on_account_id           (account_id)
#  index_status_pages_on_lower_custom_domain  (lower((custom_domain)::text)) UNIQUE WHERE (custom_domain IS NOT NULL)
#  index_status_pages_on_lower_slug           (lower((slug)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id) ON DELETE => cascade
#
FactoryBot.define do
  factory :status_page do
    account
    name { "Acme" }
    sequence(:slug) { |n| "acme-#{n}" }
  end

  factory :status_page_check do
    status_page
    check { association :check, account: status_page.account }
    sequence(:position)
  end
end

FactoryBot.define do
  factory :status_page_subscriber do
    status_page
    sequence(:email) { |n| "reader#{n}@example.org" }
    confirmation_sent_at { 1.hour.ago }

    trait :confirmed do
      confirmed_at { 1.hour.ago }
    end

    trait :unsubscribed do
      confirmed_at { 2.hours.ago }
      unsubscribed_at { 1.hour.ago }
    end
  end

  factory :status_page_notification do
    status_page
    incident { association :incident, check: association(:check, account: status_page.account) }
    event { "down" }
  end
end
