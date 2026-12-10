module Dashboard
  module StatusPages
    # Results for the status page builder's monitor picker (spec 021), in a Turbo Frame.
    # Monitors already on the page come as exclude ids and are left out.
    class MonitorSearchesController < BaseController
      LIMIT = 20

      def show
        authorize StatusPage, :search?
        exclude = params[:exclude].to_s.split(",").filter_map { Integer(it, exception: false) }
        scope = ::Checks::FilterQuery.new(Current.account.checks, q: params[:q], sort: "name").call
        @checks = scope.where.not(id: exclude).limit(LIMIT).to_a
      end
    end
  end
end
