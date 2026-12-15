module Dashboard
  # The in-app API reference (spec 030). Static; every member may read it.
  class ApiReferencesController < BaseController
    def show
      authorize :api_reference
    end
  end
end
