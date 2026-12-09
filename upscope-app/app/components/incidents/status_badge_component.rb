module Incidents
  # "Ongoing" (down tone) or "Resolved" (up tone).
  class StatusBadgeComponent < ViewComponent::Base
    def initialize(incident:)
      @incident = incident
    end

    def call
      if @incident.ongoing?
        render Ui::BadgeComponent.new(label: t("incidents.status.ongoing"), tone: :down)
      else
        render Ui::BadgeComponent.new(label: t("incidents.status.resolved"), tone: :up)
      end
    end
  end
end
