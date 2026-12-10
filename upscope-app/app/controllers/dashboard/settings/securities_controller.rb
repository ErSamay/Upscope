module Dashboard
  module Settings
    # Password and two-factor authentication cards (spec 027).
    class SecuritiesController < BaseController
      def show
        authorize :profile
        @user = Current.user
      end
    end
  end
end
