# Keyword checks (spec 011). The mode says what the user expects: "present" must be found, "absent" must not.
# They inherit the HTTP settings (spec 016), except HEAD, which returns no body.
class Check::Settings::Keyword < Check::Settings::Http
  MODES = %w[present absent].freeze

  attribute :keyword, :string
  attribute :keyword_mode, :string, default: "present"
  attribute :case_sensitive, :boolean, default: false

  validates :keyword, presence: true, length: { maximum: 200 }
  validates :keyword_mode, inclusion: { in: MODES }
  validate :method_returns_body

  def keyword=(value)
    super(value.is_a?(String) ? value.strip : value)
  end

  private

  def method_returns_body
    errors.add(:http_method, :needs_body) if http_method == "HEAD"
  end
end
