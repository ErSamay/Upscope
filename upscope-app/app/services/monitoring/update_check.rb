module Monitoring
  # Saves changes to a check for the dashboard and the API (spec 030): kind never changes, a new interval
  # reschedules the next run, and the alert channels are synced in the same transaction. Returns true or false.
  class UpdateCheck
    def initialize(check, params:, alert_channel_ids: nil, channel_rules: {})
      @check = check
      @params = params
      @alert_channel_ids = alert_channel_ids
      @channel_rules = channel_rules
    end

    def call
      @check.assign_attributes(@params.except(:kind))
      @check.reschedule_for_new_interval if @check.interval_seconds_changed?
      Check.transaction do
        saved = @check.save
        Alerting::SyncCheckChannels.new(@check, @alert_channel_ids, rules: @channel_rules).call if saved && !@alert_channel_ids.nil?
        saved
      end
    end
  end
end
