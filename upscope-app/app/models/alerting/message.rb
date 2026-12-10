module Alerting
  # One alert, in a form every channel can turn into its own payload (spec 017).
  # severity is :down, :up, :warning or :info. fields is an array of [label, value].
  Message = Data.define(:event, :title, :text, :severity, :url, :fields) do
    # The text of the link or button to url.
    def link_label
      case event.to_s
      when "down", "up" then I18n.t("alerting.messages.view_incident")
      when "test" then I18n.t("alerting.messages.open_upscope")
      when "storm_started", "storm_ended" then I18n.t("alerting.messages.view_incidents")
      else I18n.t("alerting.messages.open_monitor")
      end
    end
  end
end
