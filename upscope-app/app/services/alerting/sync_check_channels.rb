module Alerting
  # Sets a check's alert channels from submitted ids (spec 007), and each channel's delay and repeat rule
  # (spec 019). Ids of other accounts and unknown ids are ignored. Blank entries (the form's hidden empty value)
  # are ignored, so an empty list clears all. Rule values outside the allow lists are ignored.
  class SyncCheckChannels
    # rules: { channel_id => { "delay_minutes" => "5", "repeat_minutes" => "30" } }
    def initialize(check, ids, rules: {})
      @check = check
      @ids = Array(ids).filter_map { |id| Integer(id.to_s, exception: false) }
      @rules = rules.to_h.transform_keys(&:to_s)
    end

    def call
      allowed = @check.account.alert_channels.where(id: @ids).pluck(:id)
      @check.check_alert_channels.where.not(alert_channel_id: allowed).delete_all
      existing = @check.check_alert_channels.where(alert_channel_id: allowed).index_by(&:alert_channel_id)
      allowed.each do |channel_id|
        attributes = self.class.rule(@rules[channel_id.to_s])
        if (row = existing[channel_id])
          row.update!(attributes)
        else
          @check.check_alert_channels.create!(alert_channel_id: channel_id, **attributes)
        end
      end
      @check.alert_channels.reset
      allowed
    end

    # The allowed values of one submitted rule, as integers. Unknown values are left out.
    def self.rule(raw)
      raw = raw.to_h.stringify_keys
      { delay_minutes: CheckAlertChannel::DELAYS, repeat_minutes: CheckAlertChannel::REPEATS }.each_with_object({}) do |(key, allowed), rule|
        value = Integer(raw[key.to_s].to_s, exception: false)
        rule[key] = value if allowed.include?(value)
      end
    end
  end
end
