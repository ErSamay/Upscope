# Keyword checks (spec 011). The mode says what the user expects: "present" must be found, "absent" must not.
class Check::Settings::Keyword < Check::Settings::Base
  MODES = %w[present absent].freeze

  attribute :keyword, :string
  attribute :keyword_mode, :string, default: "present"
  attribute :case_sensitive, :boolean, default: false

  validates :keyword, presence: true, length: { maximum: 200 }
  validates :keyword_mode, inclusion: { in: MODES }

  def keyword=(value)
    super(value.is_a?(String) ? value.strip : value)
  end
end
