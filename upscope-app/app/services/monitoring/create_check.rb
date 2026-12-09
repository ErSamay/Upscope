module Monitoring
  # Builds a check for the account, picks its first run time with jitter, and saves it.
  # Returns the check, saved or with errors.
  class CreateCheck
    def initialize(account:, params:)
      @account = account
      @params = params
    end

    def call
      check = @account.checks.new(@params)
      # Jitter spreads checks created together (spec 000 section 7.2). Uses the interval just assigned.
      check.next_check_at = Time.current + rand(0..check.interval_seconds.to_i).seconds
      check.save
      check
    end
  end
end
