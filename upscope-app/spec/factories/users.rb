# == Schema Information
#
# Table name: users
# Database name: primary
#
#  id                       :bigint           not null, primary key
#  confirmation_sent_at     :datetime
#  confirmation_token       :string
#  confirmed_at             :datetime
#  consumed_timestep        :integer
#  email                    :string           default(""), not null
#  encrypted_password       :string           default(""), not null
#  failed_attempts          :integer          default(0), not null
#  locked_at                :datetime
#  monthly_report_enabled   :boolean          default(TRUE), not null
#  name                     :string           not null
#  otp_backup_codes         :string           is an Array
#  otp_required_for_login   :boolean          default(FALSE), not null
#  otp_secret               :string
#  remember_created_at      :datetime
#  report_unsubscribe_token :string
#  reset_password_sent_at   :datetime
#  reset_password_token     :string
#  timezone                 :string           default("Etc/UTC"), not null
#  two_factor_enabled_at    :datetime
#  unconfirmed_email        :string
#  unlock_token             :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
# Indexes
#
#  index_users_on_confirmation_token        (confirmation_token) UNIQUE
#  index_users_on_email                     (email) UNIQUE
#  index_users_on_report_unsubscribe_token  (report_unsubscribe_token) UNIQUE
#  index_users_on_reset_password_token      (reset_password_token) UNIQUE
#  index_users_on_unlock_token              (unlock_token) UNIQUE
#
FactoryBot.define do
  factory :user do
    name { Faker::Name.name }
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }
    timezone { "Etc/UTC" }
    confirmed_at { Time.current }

    trait :unconfirmed do
      confirmed_at { nil }
    end

    # Spec 027.
    trait :two_factor do
      otp_secret { User.generate_otp_secret }
      otp_required_for_login { true }
      two_factor_enabled_at { Time.current }
    end

    trait :with_account do
      after(:create) do |user|
        create(:membership, user: user, account: create(:account, name: "#{user.name}'s workspace"))
      end
    end
  end
end
