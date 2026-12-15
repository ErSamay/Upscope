json.extract! check, :id, :name, :kind, :target, :interval_seconds, :timeout_seconds, :status, :last_response_time_ms
json.last_checked_at Api::Format.time(check.last_checked_at)
json.settings Api::Format.check_settings(check)
json.group_id check.check_group_id
json.tags check.tags.map(&:name).sort
json.alert_channel_ids check.check_alert_channels.map(&:alert_channel_id).sort
json.created_at Api::Format.time(check.created_at)
json.updated_at Api::Format.time(check.updated_at)
