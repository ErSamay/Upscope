# A public page that shows chosen monitors (spec 021). Visitors see only display names, statuses,
# uptime and incident times: never targets, IPs or error messages.
# Spec 022 adds branding, layout, a password, search engine opt-out and a custom domain.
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
class StatusPage < ApplicationRecord
  include PlanFeatures
  MAX_CHECKS = 100
  SLUG_FORMAT = /\A[a-z0-9](?:[a-z0-9-]{1,48}[a-z0-9])?\z/
  RESERVED_SLUGS = %w[admin api app status www login signup help docs assets].freeze
  # No SVG: it can carry scripts. Marcel sniffs the bytes, so a renamed file is caught.
  LOGO_TYPES = %w[image/png image/jpeg image/webp].freeze
  LOGO_MAX_BYTES = 300.kilobytes
  ACCENT_FORMAT = /\A#[0-9a-f]{6}\z/
  PASSWORD_MIN = 8
  # Minutes an incident must stay open before subscribers hear about it (spec 023).
  SUBSCRIBER_DELAYS = [ 0, 5, 10, 15, 30 ].freeze
  HOST_FORMAT = /\A(?=.{1,253}\z)([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]{0,61}[a-z0-9]\z/
  HOST_CACHE_TTL = 60.seconds

  belongs_to :account
  has_many :status_page_checks, -> { order(:position, :id) }, dependent: :delete_all, inverse_of: :status_page
  has_many :checks, through: :status_page_checks
  # Spec 023. The database cascades both when a page is deleted.
  has_many :subscribers, class_name: "StatusPageSubscriber", dependent: :delete_all, inverse_of: :status_page
  has_many :notifications, class_name: "StatusPageNotification", dependent: :delete_all, inverse_of: :status_page

  accepts_nested_attributes_for :status_page_checks, allow_destroy: true

  has_one_attached :logo
  has_secure_password :password, validations: false

  enum :theme, { light: "light", dark: "dark", system: "system" }, prefix: true, validate: true
  enum :density, { wide: "wide", compact: "compact" }, prefix: true, validate: true
  enum :alignment, { left: "left", center: "center" }, prefix: true, validate: true
  enum :domain_status, { none: "none", pending: "pending", verified: "verified", failed: "failed" }, prefix: :domain, validate: true

  # "1" from the form's "Remove logo" box.
  attribute :remove_logo, :boolean, default: false

  normalizes :slug, with: ->(value) { value.to_s.strip.downcase }
  normalizes :name, with: ->(value) { value.strip }
  normalizes :accent_color, with: ->(value) { value.to_s.strip.downcase }
  normalizes :homepage_url, :footer_text, with: ->(value) { value.to_s.strip.presence }
  normalizes :custom_domain, with: ->(value) { value.to_s.strip.downcase.chomp(".").presence }

  validates :name, presence: true, length: { maximum: 100 }
  validates :slug, presence: true, length: { in: 3..50 }
  validates :slug, format: { with: SLUG_FORMAT, message: :slug_format }, allow_blank: true
  validates :slug, exclusion: { in: RESERVED_SLUGS, message: :reserved }
  validates :slug, uniqueness: { case_sensitive: false }
  validate :checks_limit
  validate :checks_in_account
  validates :accent_color, format: { with: ACCENT_FORMAT, message: :hex_color }
  validates :footer_text, length: { maximum: 200 }
  validates :subscriber_delay_minutes, inclusion: { in: SUBSCRIBER_DELAYS }
  validates :homepage_url, length: { maximum: 2048 }
  validate :homepage_url_format
  validate :logo_valid
  validates :custom_domain, uniqueness: { case_sensitive: false }, allow_nil: true
  validate :custom_domain_valid
  validates :password, length: { minimum: PASSWORD_MIN }, if: -> { password_enabled? && password.present? }
  validate :password_set_when_enabled

  before_save :reset_domain_state, if: :will_save_change_to_custom_domain?
  after_save_commit :forget_hosts, if: -> { saved_change_to_custom_domain? || saved_change_to_domain_status? }
  after_save { logo.purge_later if remove_logo && logo.attached? }

  # The verified page served on a custom domain, or nil. The id is cached per host for 60 seconds, "none" too,
  # so unknown hosts cost one query a minute at most.
  def self.for_host(host)
    host = host.to_s.downcase.chomp(".")
    return nil if host.empty? || Rails.configuration.x.app_hosts.include?(host) || Monitoring::DomainName.ip?(host)

    id = Rails.cache.fetch("status_pages/host/#{host}", expires_in: HOST_CACHE_TTL) do
      domain_verified.joins(:account).where(accounts: { plan_key: Plans::Catalog.keys_with(:custom_domain) })
                     .where("lower(custom_domain) = ?", host).pick(:id) || false
    end
    id ? find_by(id: id) : nil
  end

  def self.forget_host(host)
    Rails.cache.delete("status_pages/host/#{host.to_s.downcase}") if host.present?
  end

  # Value of a visitor's access cookie (spec 022). Bound to the current password: a change invalidates it.
  # No part of the bcrypt digest leaves the server.
  def access_token
    password_digest && Digest::SHA256.hexdigest(password_digest)[0, 32]
  end

  def protected?
    password_enabled? && password_digest.present?
  end

  # Password-protected pages are never indexed.
  def indexable?
    search_indexing? && !protected?
  end

  # Changes when anything a visitor sees may have changed: the page, a row, or a monitor's status.
  # One query. Part of the public page's cache key.
  def cache_version_for_public
    row = StatusPageCheck.where(status_page_id: id).left_joins(:check)
                         .pick(Arel.sql("max(checks.status_changed_at)"), Arel.sql("max(status_page_checks.updated_at)"),
                               Arel.sql("count(status_page_checks.id)"))
    [ updated_at, *row ].map { it.respond_to?(:utc) ? it.utc.to_i : it }.join("-")
  end

  private

  def homepage_url_format
    return if homepage_url.blank?

    uri = URI.parse(homepage_url)
    errors.add(:homepage_url, :http_url) unless %w[http https].include?(uri.scheme&.downcase) && uri.host.present?
  rescue URI::InvalidURIError
    errors.add(:homepage_url, :http_url)
  end

  def logo_valid
    return unless logo.attached? && attachment_changes["logo"]

    errors.add(:logo, :logo_type) unless LOGO_TYPES.include?(logo.blob.content_type)
    errors.add(:logo, :logo_size, size: "#{LOGO_MAX_BYTES / 1.kilobyte} KB") if logo.blob.byte_size > LOGO_MAX_BYTES
  end

  def custom_domain_valid
    return if custom_domain.nil?
    return errors.add(:custom_domain, :host_format) unless HOST_FORMAT.match?(custom_domain)

    registrable = Monitoring::DomainName.registrable(custom_domain)
    return errors.add(:custom_domain, :host_format) if registrable.nil?
    return errors.add(:custom_domain, :apex) if registrable == custom_domain

    errors.add(:custom_domain, :own_domain) if own_domain?(custom_domain)
  end

  # Our APP_HOST and anything under its registrable domain.
  def own_domain?(host)
    app_host = ENV.fetch("APP_HOST", "").downcase.presence || "localhost"
    own = Monitoring::DomainName.registrable(app_host) || app_host
    host == own || host.end_with?(".#{own}")
  end

  def password_set_when_enabled
    errors.add(:password, :blank) if password_enabled? && password_digest.blank?
  end

  def forget_hosts
    Array(saved_change_to_custom_domain || custom_domain).each { self.class.forget_host(it) }
  end

  def reset_domain_state
    self.domain_failed_checks = 0
    self.domain_checked_at = nil
    self.domain_verified_at = nil
    self.domain_dns_answer = nil
    if custom_domain
      self.domain_status = "pending"
      self.domain_pending_since = Time.current
    else
      self.domain_status = "none"
      self.domain_pending_since = nil
    end
  end

  def kept_rows
    status_page_checks.reject(&:marked_for_destruction?)
  end

  def checks_limit
    errors.add(:status_page_checks, :too_many, count: MAX_CHECKS) if kept_rows.size > MAX_CHECKS
  end

  def checks_in_account
    ids = kept_rows.map(&:check_id).compact.uniq
    return if ids.empty?

    errors.add(:status_page_checks, :foreign_check) if Check.where(id: ids, account_id: account_id).count != ids.size
  end
end
