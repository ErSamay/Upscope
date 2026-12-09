module Monitoring
  # Runs one check. A slow check never runs twice at once: a second job is discarded.
  class RunCheckJob < ApplicationJob
    queue_as :checks

    limits_concurrency to: 1, key: ->(check_id) { check_id }, duration: 2.minutes, on_conflict: :discard

    # The check was deleted after it was claimed.
    discard_on ActiveRecord::RecordNotFound

    def perform(check_id)
      check = Check.find(check_id)
      return if check.paused? || check.maintenance?

      logger.tagged("check_id=#{check.id}", "account_id=#{check.account_id}") do
        Monitoring::RunCheck.new(check).call
      end
    end
  end
end
