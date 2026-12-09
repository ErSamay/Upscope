module Dashboard
  # Wordmark, nav items and the account block. Used on desktop and inside the mobile drawer.
  class SidebarComponent < ViewComponent::Base
    def initialize(items:, active_key:, user:)
      @items = items
      @active_key = active_key&.to_sym
      @user = user
    end
  end
end
