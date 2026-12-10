# An email subscriber of a status page (spec 023). Counts only after confirming (double opt-in).
# The row stays after unsubscribing, so the opt-out is honored forever.
# == Schema Information
#
# Table name: status_page_subscribers
# Database name: primary
#
#  id                   :bigint           not null, primary key
#  confirmation_sent_at :datetime
#  confirmed_at         :datetime
#  email                :string(254)      not null
#  token                :string(32)       not null
#  unsubscribed_at      :datetime
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  status_page_id       :bigint           not null
#
# Indexes
#
#  index_status_page_subscribers_on_status_page_id_and_email  (status_page_id,email) UNIQUE
#  index_status_page_subscribers_on_token                     (token) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (status_page_id => status_pages.id) ON DELETE => cascade
#
class StatusPageSubscriber < ApplicationRecord
  CONFIRM_WITHIN = 48.hours

  belongs_to :status_page

  has_secure_token :token, length: 32

  normalizes :email, with: -> { it.strip.downcase }

  validates :email, presence: true, length: { maximum: 254 }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :email, uniqueness: { scope: :status_page_id }

  scope :confirmed, -> { where.not(confirmed_at: nil).where(unsubscribed_at: nil) }
  scope :pending, -> { where(confirmed_at: nil, unsubscribed_at: nil) }
  scope :unsubscribed, -> { where.not(unsubscribed_at: nil) }

  def confirmed? = confirmed_at.present? && unsubscribed_at.nil?
  def unsubscribed? = unsubscribed_at.present?

  # Confirmation links work for 48 hours after the last one was sent.
  def confirmation_expired?(now = Time.current)
    confirmation_sent_at.nil? || confirmation_sent_at < now - CONFIRM_WITHIN
  end

  def state
    if unsubscribed? then :unsubscribed
    elsif confirmed? then :confirmed
    else :pending
    end
  end

  def confirm!(now = Time.current)
    update!(confirmed_at: now) unless confirmed?
  end

  def unsubscribe!(now = Time.current)
    update!(unsubscribed_at: now) unless unsubscribed?
  end
end
