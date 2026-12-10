module Dashboard
  # Sidebar items, in order. Each page marks its item with content_for(:nav_key, :key).
  class Navigation
    Item = Data.define(:key, :label_key, :icon, :path_helper)

    ITEMS = [
      Item.new(key: :dashboard, label_key: "dashboard.nav.dashboard", icon: "home", path_helper: :authenticated_root_path),
      Item.new(key: :monitors, label_key: "dashboard.nav.monitors", icon: "signal", path_helper: :checks_path),
      Item.new(key: :incidents, label_key: "dashboard.nav.incidents", icon: "shield-exclamation", path_helper: :incidents_path),
      Item.new(key: :status_pages, label_key: "dashboard.nav.status_pages", icon: "rectangle-stack", path_helper: :status_pages_path),
      Item.new(key: :maintenance, label_key: "dashboard.nav.maintenance", icon: "wrench-screwdriver", path_helper: :maintenance_windows_path),
      Item.new(key: :team, label_key: "dashboard.nav.team", icon: "users", path_helper: :memberships_path),
      # Integrations stays last.
      Item.new(key: :integrations, label_key: "dashboard.nav.integrations", icon: "puzzle-piece", path_helper: :alert_channels_path)
    ].freeze
  end
end
