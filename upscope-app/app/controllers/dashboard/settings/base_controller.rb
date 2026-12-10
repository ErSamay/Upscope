module Dashboard
  module Settings
    # Parent of the settings pages (spec 027): the settings layout with its sub-menu.
    class BaseController < Dashboard::BaseController
      layout "settings"
    end
  end
end
