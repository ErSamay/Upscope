module Dashboard
  # Switch workspace from the account menu (spec 026). BaseController checks session[:account_id] on every request.
  class CurrentAccountsController < BaseController
    def update
      membership = Current.user.memberships.find_by!(account_id: params[:account_id])
      authorize membership, :switch?
      session[:account_id] = membership.account_id
      redirect_to authenticated_root_path, status: :see_other
    end
  end
end
