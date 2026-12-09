module Monitoring
  # Pure status rules from spec 000 section 7.1. No database access.
  module StatusMachine
    CONFIRMATIONS = 2
    VERIFY_DELAY = 20.seconds
    FROZEN = %w[paused maintenance].freeze

    # Returns { status:, consecutive_failures:, verify: }. verify means "re-check after VERIFY_DELAY".
    def self.next(status:, consecutive_failures:, passed:)
      status = status.to_s
      return state(status, consecutive_failures, false) if FROZEN.include?(status)
      return state("up", 0, false) if passed

      failed(status, consecutive_failures.to_i + 1)
    end

    def self.failed(status, failures)
      case status
      when "pending", "up" then state("verifying", 1, true)
      when "verifying" then failures >= CONFIRMATIONS ? state("down", failures, false) : state("verifying", failures, true)
      when "down" then state("down", failures, false)
      else raise ArgumentError, "Unknown status: #{status}"
      end
    end

    def self.state(status, consecutive_failures, verify)
      { status:, consecutive_failures:, verify: }
    end

    private_class_method :failed, :state
  end
end
