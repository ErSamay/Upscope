module Dashboard
  # Sidebar items, in order. Each page marks its item with content_for(:nav_key, :key).
  class Navigation
    Item = Data.define(:key, :label_key, :icon, :path_helper)

    ITEMS = [
      Item.new(key: :dashboard, label_key: "dashboard.nav.dashboard", icon: "home", path_helper: :authenticated_root_path),
      Item.new(key: :monitors, label_key: "dashboard.nav.monitors", icon: "signal", path_helper: :checks_path)
      # Later specs add items here, one line each, in this order:
      # monitors (004), incidents (006), status_pages (021), maintenance (024),
      # team (026), integrations (017)
    ].freeze
  end
end
