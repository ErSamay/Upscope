module Public
  # The link in a deletion email (spec 027). GET shows a final "Delete" button; POST deletes.
  # A user is deleted at once; a workspace goes in Accounts::DestroyAccountJob.
  class AccountDeletionsController < ApplicationController
    layout "auth"

    before_action :set_request

    def show; end

    def create
      @deletion.with_lock do
        return render(:expired, status: :gone) unless @deletion.usable?

        @deletion.workspace? ? delete_workspace : delete_user
      end
    end

    private

    def set_request
      @deletion = DeletionRequest.find_by_token(params[:token])
      render :expired, status: :gone unless @deletion&.usable? && still_allowed?
    end

    # A workspace deletion needs the requester to still be an owner there.
    def still_allowed?
      !@deletion.workspace? || @deletion.account.memberships.owner.exists?(user_id: @deletion.user_id)
    end

    def delete_workspace
      @deletion.update!(confirmed_at: Time.current)
      Accounts::DestroyAccountJob.perform_later(@deletion.account_id)
      @account_name = @deletion.account.name
      render :workspace_deleted
    end

    def delete_user
      user = @deletion.user
      signed_in_as_user = current_user&.id == user.id
      return render(:blocked, status: :unprocessable_content) unless Accounts::DestroyUser.new(user).call

      sign_out(:user) if signed_in_as_user
      render :user_deleted
    end
  end
end
