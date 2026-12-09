# HTTP check settings (spec 016): method, up status codes, redirects and the slow threshold.
# Keyword checks inherit them. Values equal to the defaults are not stored, so a plain check keeps settings {}.
class Check::Settings::Http < Check::Settings::Base
  METHODS = %w[GET HEAD POST PUT PATCH DELETE OPTIONS].freeze
  BODY_METHODS = %w[POST PUT PATCH DELETE].freeze
  SLOW_RANGE = (100..60_000)
  DEFAULTS = { "http_method" => "GET", "up_status_codes" => "200-399", "follow_redirects" => true }.freeze

  attribute :http_method, :string, default: "GET"
  attribute :up_status_codes, :string, default: "200-399"
  attribute :follow_redirects, :boolean, default: true
  attribute :slow_threshold_ms, :integer

  # Set by Check before validation, for the "below the timeout" rule. Not stored.
  attr_accessor :timeout_seconds

  validates :http_method, inclusion: { in: METHODS }
  validates :slow_threshold_ms, numericality: { only_integer: true, in: SLOW_RANGE }, allow_nil: true
  validate :status_codes_parse
  validate :slow_below_timeout

  def http_method=(value)
    super(value.to_s.strip.upcase.presence)
  end

  # Normalized spacing when it parses; kept as typed otherwise, so the form shows it with the error.
  def up_status_codes=(value)
    super(Monitoring::StatusCodeList.parse(value).to_s)
  rescue ArgumentError
    super
  end

  def status_code_list
    Monitoring::StatusCodeList.parse(up_status_codes)
  end

  def body_allowed?
    BODY_METHODS.include?(http_method)
  end

  def to_h
    super.reject { |key, value| DEFAULTS.key?(key) && DEFAULTS[key] == value }
  end

  private

  def status_codes_parse
    status_code_list
  rescue ArgumentError => error
    errors.add(:up_status_codes, error.message)
  end

  def slow_below_timeout
    return if slow_threshold_ms.nil? || timeout_seconds.nil?

    errors.add(:slow_threshold_ms, :below_timeout) if slow_threshold_ms >= timeout_seconds.to_i * 1000
  end
end
