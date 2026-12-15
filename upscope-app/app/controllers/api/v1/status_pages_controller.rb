module Api
  module V1
    # Status pages without password digests (spec 030).
    class StatusPagesController < BaseController
      def index
        @status_pages = paginate(Current.account.status_pages.includes(:status_page_checks).order(:name, :id))
      end

      def show
        @status_page = Current.account.status_pages.find(params[:id])
      end
    end
  end
end
