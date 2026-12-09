module Dashboard
  # The dashboard home: status at a glance (spec 010). Every number comes from Dashboard::Overview.
  class HomesController < BaseController
    def show
      authorize :home, :show?
      @overview = Dashboard::Overview.new(Current.account)
    end
  end
end
