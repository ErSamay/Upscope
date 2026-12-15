module Maintenance
  # Every minute (spec 024): checks covered by an enabled window now go into maintenance, and checks in maintenance
  # that no window covers any more come out. A deleted or disabled window simply covers nothing.
  # Overlapping windows keep a check in until none covers it. Paused checks are left alone.
  class ApplyWindowsJob < ApplicationJob
    queue_as :maintenance

    def perform(now: Time.current)
      covered = covered_now(now)

      Check.where(id: covered.keys).where.not(status: %w[maintenance paused]).find_each do |check|
        StartForCheck.new(check, window_id: covered[check.id], now: now).call
      end
      Check.where(status: "maintenance").where.not(id: covered.keys).find_each do |check|
        EndForCheck.new(check, now: now).call
      end
    end

    private

    # { check_id => window_id } for every window running at `now`.
    def covered_now(now)
      covered = {}
      # Windows are kept but skipped while the plan lacks maintenance windows (spec 031).
      MaintenanceWindow.enabled.joins(:account).where(accounts: { plan_key: Plans::Catalog.keys_with(:maintenance_windows) })
                       .includes(:maintenance_window_checks).find_each do |window|
        next unless window.schedule.occurrence_at(now)

        ids = window.applies_to_all ? Check.where(account_id: window.account_id).pluck(:id) : window.maintenance_window_checks.map(&:check_id)
        ids.each { covered[it] ||= window.id }
      end
      covered
    end
  end
end
