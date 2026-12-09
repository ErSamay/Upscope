module Monitoring
  # "Up status codes" of an HTTP check (spec 016), like "200-299, 401". Pure.
  class StatusCodeList
    MAX_PARTS = 20
    VALID = (100..599)
    PART = /\A(\d{3})(?:\s*-\s*(\d{3}))?\z/

    attr_reader :ranges

    # Raises ArgumentError with a message the form shows.
    def self.parse(text)
      parts = text.to_s.split(",").map(&:strip).reject(&:empty?)
      raise ArgumentError, I18n.t("monitoring.status_codes.empty") if parts.empty?
      raise ArgumentError, I18n.t("monitoring.status_codes.too_many", count: MAX_PARTS) if parts.size > MAX_PARTS

      new(parts.map { |part| range_for(part) })
    end

    def self.range_for(part)
      match = part.match(PART) or raise ArgumentError, I18n.t("monitoring.status_codes.invalid", part: part)
      first = match[1].to_i
      last = (match[2] || match[1]).to_i
      raise ArgumentError, I18n.t("monitoring.status_codes.out_of_range") unless VALID.cover?(first) && VALID.cover?(last)
      raise ArgumentError, I18n.t("monitoring.status_codes.backwards", part: part) if first > last

      first..last
    end

    def initialize(ranges)
      @ranges = ranges
    end

    def include?(code)
      ranges.any? { it.cover?(code.to_i) }
    end

    def to_s
      ranges.map { it.size == 1 ? it.first.to_s : "#{it.first}-#{it.last}" }.join(", ")
    end
  end
end
