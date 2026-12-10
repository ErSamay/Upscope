module Dashboard
  module Checks
    # Monitor groups (spec 025): list, create, rename and reorder, delete (monitors become ungrouped).
    # Create also answers the monitor form's "New group" modal with a Turbo Stream that selects the new group.
    class GroupsController < BaseController
      before_action :set_group, only: %i[update destroy]

      def index
        authorize CheckGroup
        @groups = policy_scope(CheckGroup).ordered.to_a
        @counts = Check.where(check_group_id: @groups.map(&:id)).group(:check_group_id).count
        @new_group = CheckGroup.new
      end

      def create
        @group = authorize Current.account.check_groups.new(group_params)
        @group.position = Current.account.check_groups.maximum(:position).to_i + 1 if group_params[:position].blank?
        saved = @group.save
        respond_to do |format|
          format.turbo_stream { render status: saved ? :ok : :unprocessable_content }
          format.html do
            if saved
              redirect_to checks_groups_path, notice: t(".success"), status: :see_other
            else
              redirect_to checks_groups_path, alert: @group.errors.full_messages.to_sentence, status: :see_other
            end
          end
        end
      end

      def update
        if @group.update(group_params)
          redirect_to checks_groups_path, notice: t(".success"), status: :see_other
        else
          redirect_to checks_groups_path, alert: @group.errors.full_messages.to_sentence, status: :see_other
        end
      end

      def destroy
        @group.destroy!
        redirect_to checks_groups_path, notice: t(".success"), status: :see_other
      end

      private

      def set_group
        @group = authorize Current.account.check_groups.find(params[:id])
      end

      def group_params
        params.expect(check_group: %i[name position])
      end
    end
  end
end
