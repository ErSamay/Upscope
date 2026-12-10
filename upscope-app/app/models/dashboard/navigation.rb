module Dashboard
  # Sidebar items, in order. Each page marks its item with content_for(:nav_key, :key).
  class Navigation
    Item = Data.define(:key, :label_key, :icon, :path_helper)

    ITEMS = [
      Item.new(key: :dashboard, label_key: "dashboard.nav.dashboard", icon: "home", path_helper: :authenticated_root_path),
      Item.new(key: :monitors, label_key: "dashboard.nav.monitors", icon: "signal", path_helper: :checks_path),
      Item.new(key: :incidents, label_key: "dashboard.nav.incidents", icon: "shield-exclamation", path_helper: :incidents_path),
      # Later specs add items here, one line each, in this order:
      # status_pages (021), maintenance (024),
      # team (026). Integrations stays last.
      Item.new(key: :integrations, label_key: "dashboard.nav.integrations", icon: "puzzle-piece", path_helper: :alert_channels_path)
    ].freeze
  end
end
