# Port checks (spec 013). A preset sets the port; only "custom" uses the submitted port.
class Check::Settings::Port < Check::Settings::Base
  PRESETS = {
    "http" => 80, "https" => 443, "ftp" => 21, "ssh" => 22, "smtp" => 25, "smtps" => 465, "submission" => 587,
    "pop3" => 110, "imap" => 143, "imaps" => 993, "mysql" => 3306, "postgresql" => 5432, "redis" => 6379
  }.freeze
  CUSTOM = "custom".freeze

  attribute :preset, :string, default: CUSTOM
  attribute :port, :integer

  validates :preset, inclusion: { in: PRESETS.keys + [ CUSTOM ] }
  validates :port, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 65_535 }

  # The preset wins over a submitted port, so a tampered port is ignored.
  def port
    PRESETS.fetch(preset.to_s) { super }
  end

  def to_h
    super.merge("port" => port).compact
  end
end
