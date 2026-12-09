module Alerting
  # Sets a check's alert channels from submitted ids (spec 007). Ids of other accounts and unknown ids
  # are ignored. Blank entries (the form's hidden empty value) are ignored, so an empty list clears all.
  class SyncCheckChannels
    def initialize(check, ids)
      @check = check
      @ids = Array(ids).filter_map { |id| Integer(id.to_s, exception: false) }
    end

    def call
      allowed = @check.account.alert_channels.where(id: @ids).pluck(:id)
      @check.check_alert_channels.where.not(alert_channel_id: allowed).delete_all
      (allowed - @check.check_alert_channels.pluck(:alert_channel_id)).each do |channel_id|
        @check.check_alert_channels.create!(alert_channel_id: channel_id)
      end
      @check.alert_channels.reset
      allowed
    end
  end
end
