module Dashboard
  # The Team page (spec 026): members, pending invitations, role changes and removal.
  class MembershipsController < BaseController
    before_action :set_membership, only: %i[update destroy]

    def index
      @memberships = policy_scope(Membership).includes(:user).order(:created_at, :id)
      @invitations = policy(Invitation).index? ? policy_scope(Invitation).pending.includes(:invited_by).order(:created_at) : Invitation.none
    end

    def update
      role = params.require(:membership).fetch(:role, "").to_s
      action = role == "owner" && @membership.user_id != Current.user.id ? :make_owner? : :update?
      authorize @membership, action
      raise Pundit::NotAuthorizedError if action == :update? && policy(@membership).assignable_roles.exclude?(role)

      if Accounts::ChangeRole.new(membership: @membership, role: role).call
        redirect_to memberships_path, notice: t(".success", name: @membership.user.name), status: :see_other
      else
        redirect_to memberships_path, alert: @membership.errors.full_messages.to_sentence, status: :see_other
      end
    end

    def destroy
      authorize @membership
      if Accounts::RemoveMember.new(@membership).call
        redirect_to memberships_path, notice: t(".success", name: @membership.user.name), status: :see_other
      else
        redirect_to memberships_path, alert: @membership.errors.full_messages.to_sentence, status: :see_other
      end
    end

    private

    def set_membership
      @membership = policy_scope(Membership).find(params[:id])
    end
  end
end
