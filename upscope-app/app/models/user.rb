# A person who logs in to the app. Admins are AdminUser, not User.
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
class User < ApplicationRecord
  # User-only Devise options are set here, so AdminUser is not affected.
  # two_factor_authenticatable replaces database_authenticatable (spec 027). Never load both: that lets users skip 2FA.
  # 10 backup codes of 10 hex characters (otp_backup_code_length is in bytes, see the gem's source).
  devise :two_factor_authenticatable, :two_factor_backupable, :registerable, :recoverable, :rememberable,
         :validatable, :confirmable, :lockable,
         otp_number_of_backup_codes: 10, otp_backup_code_length: 5,
         password_length: 8..128,
         lock_strategy: :failed_attempts, unlock_strategy: :both,
         maximum_attempts: 10, unlock_in: 1.hour,
         allow_unconfirmed_access_for: 0.days,
         confirm_within: 3.days,
         remember_for: 2.weeks

  has_many :memberships, dependent: :destroy
  has_many :deletion_requests # rubocop:disable Rails/HasManyOrHasOneDependent -- the database cascades them
  # One-click "Turn off monthly reports" link (spec 028).
  has_secure_token :report_unsubscribe_token, length: 32
  has_many :accounts, through: :memberships

  validates :name, presence: true, length: { maximum: 100 }
  validates :timezone, timezone: true

  # Notify-only members receive alerts but cannot log in (spec 003).
  # A user with no membership can log in, and Dashboard::BaseController signs them out.
  def active_for_authentication?
    super && !notify_only?
  end

  def two_factor_enabled?
    otp_required_for_login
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
