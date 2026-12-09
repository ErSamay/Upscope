module Users
  class UnlocksController < Devise::UnlocksController
    include AuthRateLimited

    layout "auth"
    auth_rate_limit to: 5, within: 10.minutes
  end
end
