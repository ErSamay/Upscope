module Dashboard
  # The dashboard home. Numbers and cards come in spec 010.
  class HomesController < BaseController
    def show
      authorize :home, :show?
    end
  end
end
