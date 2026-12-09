# Accepts any IANA timezone name that TZInfo knows, for example "Asia/Kolkata".
# Usage: validates :timezone, timezone: true
class TimezoneValidator < ActiveModel::EachValidator
  FALLBACK = "Etc/UTC".freeze

  def self.valid?(value)
    return false if value.blank?

    TZInfo::Timezone.get(value.to_s)
    true
  rescue TZInfo::InvalidTimezoneIdentifier
    false
  end

  def validate_each(record, attribute, value)
    record.errors.add(attribute, options[:message] || :invalid) unless self.class.valid?(value)
  end
end
