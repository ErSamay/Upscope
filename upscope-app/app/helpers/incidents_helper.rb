# Small text helpers for incident pages (spec 006).
module IncidentsHelper
  def incident_cause_label(incident)
    Monitoring::ErrorCodes.label(incident.cause_code, status_code: incident.status_code)
  end

  def incident_duration_label(incident)
    duration = Incidents::DurationLabel.call(incident.duration_seconds)
    incident.ongoing? ? t("incidents.ongoing_for", duration: duration) : duration
  end
end
