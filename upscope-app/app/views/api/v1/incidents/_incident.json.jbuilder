json.extract! incident, :id, :resolution, :cause_code, :cause_message, :status_code
json.monitor_id incident.check_id
json.state incident.ongoing? ? "open" : "resolved"
json.started_at Api::Format.time(incident.started_at)
json.resolved_at Api::Format.time(incident.resolved_at)
json.duration_seconds incident.duration_seconds
