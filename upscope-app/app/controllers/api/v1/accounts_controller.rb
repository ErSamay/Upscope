module Api
  module V1
    # The key's workspace with its plan and usage counts (spec 030).
    class AccountsController < BaseController
      def show
        @account = Current.account
      end
    end
  end
end
