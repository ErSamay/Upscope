module StatusPages
  # The banner of a public page (spec 021), over the monitors that are not paused.
  # Returns :none, :operational, :major, :partial, or :maintenance when nothing is wrong but a monitor is in a
  # maintenance window (spec 024).
  module OverallStatus
    TONES = { none: :neutral, operational: :up, major: :down, partial: :warn, maintenance: :info }.freeze
    PROBLEMS = %w[down verifying].freeze

    def self.call(statuses)
      active = statuses.map(&:to_s).reject { it == "paused" }
      return :none if active.empty?
      if active.none? { PROBLEMS.include?(it) }
        return active.include?("maintenance") ? :maintenance : :operational
      end

      return :major if active.all?("down")

      :partial
    end

    def self.tone(overall) = TONES.fetch(overall)
  end
end
