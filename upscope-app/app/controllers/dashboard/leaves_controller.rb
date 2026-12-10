module Dashboard
  # "Leave workspace" from the account menu (spec 026). The last owner cannot leave.
  class LeavesController < BaseController
    def create
      membership = Current.membership
      authorize membership, :leave?
      if Accounts::RemoveMember.new(membership).call
        session.delete(:account_id)
        redirect_to authenticated_root_path, notice: t(".success", account: membership.account.name), status: :see_other
      else
        redirect_back_or_to authenticated_root_path, alert: membership.errors.full_messages.to_sentence, status: :see_other
      end
    end
  end
end
