json.data do
  json.partial! "api/v1/incidents/incident", incident: @incident
  json.events @events do |event|
    json.kind event.kind
    json.occurred_at Api::Format.time(event.occurred_at)
  end
end
