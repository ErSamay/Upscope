module Dashboard
  # Bottom of the sidebar: avatar, name and a menu with the email and "Log out".
  class AccountMenuComponent < ViewComponent::Base
    def initialize(user:)
      @user = user
    end
  end
end
