module Dashboard
  module StatusPages
    # Subscribers of one status page (spec 023): list with search, and remove. Removing keeps the row as
    # unsubscribed, so that person is never mailed again.
    class SubscribersController < BaseController
      PER_PAGE = 50

      before_action :set_page

      def index
        @q = params[:q].to_s.strip.first(254)
        scope = @page.subscribers.order(created_at: :desc, id: :desc)
        scope = scope.where("email ILIKE ?", "%#{StatusPageSubscriber.sanitize_sql_like(@q.downcase)}%") if @q.present?
        @pagy, @subscribers = pagy(:offset, scope, limit: PER_PAGE)
        @confirmed_count = @page.subscribers.confirmed.count
      end

      def destroy
        @page.subscribers.find(params[:id]).unsubscribe!
        redirect_to status_page_subscribers_path(@page, q: params[:q].presence), notice: t(".success"), status: :see_other
      end

      private

      def set_page
        @page = policy_scope(StatusPage).find(params[:status_page_id])
        authorize @page, "#{action_name}?", policy_class: StatusPageSubscriberPolicy
      end
    end
  end
end
