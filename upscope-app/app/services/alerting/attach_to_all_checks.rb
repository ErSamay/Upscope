module Alerting
  # Links a new channel to every check of its account, in one statement (spec 017).
  # The unique index on (check_id, alert_channel_id) makes it safe to repeat.
  class AttachToAllChecks
    def initialize(channel)
      @channel = channel
    end

    def call
      now = Time.current
      rows = @channel.account.checks.pluck(:id).map { |check_id| { check_id:, alert_channel_id: @channel.id, created_at: now } }
      return 0 if rows.empty?

      CheckAlertChannel.insert_all(rows, unique_by: %i[check_id alert_channel_id]).length
    end
  end
end
