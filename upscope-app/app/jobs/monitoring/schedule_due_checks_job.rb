module Monitoring
  # Every 5 seconds (config/recurring.yml). Claims due checks in batches and enqueues one run each.
  class ScheduleDueChecksJob < ApplicationJob
    queue_as :default

    BATCH_SIZE = 1000
    MAX_BATCHES = 5

    def perform
      total = 0
      MAX_BATCHES.times do
        ids = Monitoring::ClaimDueChecks.new.call(limit: BATCH_SIZE)
        ActiveJob.perform_all_later(ids.map { |id| Monitoring::RunCheckJob.new(id) }) if ids.any?
        total += ids.size
        break if ids.size < BATCH_SIZE
      end
      logger.tagged("scheduler") { logger.info("Enqueued #{total} checks") }
    end
  end
end
