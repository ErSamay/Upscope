module Dashboard
  # Bottom of the sidebar: avatar, name and a menu with the email, the workspaces when there are several
  # (spec 026), "Leave workspace" for a non-owner, and "Log out".
  class AccountMenuComponent < ViewComponent::Base
    def initialize(user:, current_membership: Current.membership)
      @user = user
      @current_membership = current_membership
    end

    private

    # The layout renders the sidebar twice (desktop and drawer); the query cache answers the second time.
    def workspaces
      @workspaces ||= @user.memberships.where.not(role: :notify_only).includes(:account).order(:created_at, :id).to_a
    end

    def workspace_label(membership)
      current = membership.account_id == @current_membership&.account_id
      "#{'✓ ' if current}#{membership.account.name} · #{t("team.roles.#{membership.role}.name")}"
    end

    def can_leave?
      @current_membership.present? && !@current_membership.owner?
    end
  end
end
