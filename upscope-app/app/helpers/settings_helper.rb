module SettingsHelper
  # The settings sub-menu (spec 027), in order. Later specs add Notifications (028) and SLA (029) here.
  def settings_menu_items
    [
      [ :profile, settings_profile_path, true ],
      [ :workspace, settings_workspace_path, policy(Current.account).show? ],
      [ :security, settings_security_path, true ],
      [ :notifications, settings_notifications_path, true ],
      [ :sla, settings_sla_policies_path, policy(SlaPolicy).index? ],
      [ :plan, settings_plan_path, policy(:plan).show? ]
    ].filter_map { |key, path, visible| [ key, t("dashboard.settings.menu.#{key}"), path ] if visible }
  end

  # IANA zones grouped by region, each with its GMT offset, plus the current value when it is not listed.
  def grouped_time_zone_choices(current)
    zones = ActiveSupport::TimeZone.all.uniq { it.tzinfo.name }
    groups = zones.group_by { it.tzinfo.name.split("/").first }
                  .transform_values { |list| list.map { [ "(GMT#{it.formatted_offset}) #{it.tzinfo.name}", it.tzinfo.name ] } }
    groups["Other"] = [ [ current, current ] ] if current.present? && zones.none? { it.tzinfo.name == current }
    groups
  end
end
