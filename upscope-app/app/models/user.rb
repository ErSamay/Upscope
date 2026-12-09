# A person who logs in to the app. Admins are AdminUser, not User.
# == Schema Information
#
# Table name: users
# Database name: primary
#
#  id                     :bigint           not null, primary key
#  confirmation_sent_at   :datetime
#  confirmation_token     :string
#  confirmed_at           :datetime
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  failed_attempts        :integer          default(0), not null
#  locked_at              :datetime
#  name                   :string           not null
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  timezone               :string           default("Etc/UTC"), not null
#  unconfirmed_email      :string
#  unlock_token           :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_confirmation_token    (confirmation_token) UNIQUE
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_unlock_token          (unlock_token) UNIQUE
#
class User < ApplicationRecord
  # User-only Devise options are set here, so AdminUser is not affected.
  devise :database_authenticatable, :registerable, :recoverable, :rememberable,
         :validatable, :confirmable, :lockable,
         password_length: 8..128,
         lock_strategy: :failed_attempts, unlock_strategy: :both,
         maximum_attempts: 10, unlock_in: 1.hour,
         allow_unconfirmed_access_for: 0.days,
         confirm_within: 3.days,
         remember_for: 2.weeks

  has_many :memberships, dependent: :destroy
  has_many :accounts, through: :memberships

  validates :name, presence: true, length: { maximum: 100 }
  validates :timezone, timezone: true

  # Notify-only members receive alerts but cannot log in (spec 003).
  # A user with no membership can log in, and Dashboard::BaseController signs them out.
  def active_for_authentication?
    super && !notify_only?
  end

  def inactive_message
    notify_only? ? :notify_only : super
  end

  private

  def notify_only?
    roles = memberships.pluck(:role)
    roles.any? && roles.all?("notify_only")
  end
end
