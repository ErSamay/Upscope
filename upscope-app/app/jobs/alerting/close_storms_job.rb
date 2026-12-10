module Alerting
  # Every minute (spec 020): ends each storm that no incident joined for one full window, then sends its summary
  # to the channels that got the storm alert. Holds the same advisory lock as Alerting::StormGuard.
  class CloseStormsJob < ApplicationJob
    queue_as :alerts

    def perform
      AlertStorm.active.includes(:account).find_each do |storm|
        close(storm) if quiet?(storm)
      end
    end

    private

    def quiet?(storm)
      storm.last_incident_at < storm.account.storm_window_seconds.seconds.ago
    end

    def close(storm)
      ended = AlertStorm.transaction do
        StormGuard.lock(storm.account_id)
        storm.reload
        next false unless storm.active? && quiet?(storm)

        storm.update!(ended_at: Time.current)
      end
      DispatchStorm.new(storm, :storm_ended).call if ended
    end
  end
end
