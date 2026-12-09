module Incidents
  # Refreshes open incident pages: the account's list and the incident's detail page (spec 006).
  # Pages morph, so scroll and open menus stay.
  class BroadcastIncident
    def initialize(incident)
      @incident = incident
    end

    def call
      Turbo::StreamsChannel.broadcast_refresh_later_to(@incident.account, :incidents)
      Turbo::StreamsChannel.broadcast_refresh_later_to(@incident)
      Turbo::StreamsChannel.broadcast_refresh_later_to(@incident.account, :dashboard)
    end
  end
end
