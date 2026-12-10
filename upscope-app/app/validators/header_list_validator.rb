# Request header rows: [{ "name", "value" }, ...] (spec 016, extracted in spec 018).
# Usage: validates :headers, header_list: { max: 10, reserved: %w[content-type x-upscope-*] }
# Reserved names end with "*" for a prefix. Forbidden names (request smuggling, hop by hop) apply always.
class HeaderListValidator < ActiveModel::EachValidator
  NAME_MAX = 100
  VALUE_MAX = 2000
  # RFC 7230 token characters.
  NAME = /\A[!#$%&'*+.^_`|~0-9A-Za-z-]+\z/
  FORBIDDEN = %w[host content-length transfer-encoding connection upgrade te trailer proxy-*].freeze

  # Rows from an array or a form hash of rows, stripped, with blank rows dropped.
  def self.normalize(value)
    rows = value.is_a?(Hash) ? value.values : Array(value)
    rows.filter_map do |row|
      row = row.to_h.stringify_keys
      name = row["name"].to_s.strip
      header_value = row["value"].to_s.strip
      { "name" => name, "value" => header_value } unless name.empty? && header_value.empty?
    end
  end

  def self.matches?(patterns, name)
    name = name.downcase
    patterns.any? { |pattern| pattern.end_with?("*") ? name.start_with?(pattern.delete_suffix("*")) : name == pattern }
  end

  def validate_each(record, attribute, headers)
    headers = Array(headers)
    max = options.fetch(:max)
    return record.errors.add(attribute, :too_many, count: max) if headers.size > max

    headers.each { |header| validate_header(record, attribute, header) }
  end

  private

  def validate_header(record, attribute, header)
    name = header["name"].to_s
    value = header["value"].to_s
    return record.errors.add(attribute, :invalid_name, name: name.truncate(40)) unless name.match?(NAME) && name.length <= NAME_MAX
    return record.errors.add(attribute, :forbidden_name, name: name) if self.class.matches?(FORBIDDEN, name)
    return record.errors.add(attribute, :reserved_name, name: name) if self.class.matches?(options.fetch(:reserved, []), name)
    return record.errors.add(attribute, :value_too_long, name: name) if value.length > VALUE_MAX

    record.errors.add(attribute, :invalid_value, name: name) if value.match?(/[\r\n]/)
  end
end
