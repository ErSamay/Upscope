json.data @incidents, partial: "api/v1/incidents/incident", as: :incident
json.partial! "api/v1/shared/meta", pagy: @pagy
