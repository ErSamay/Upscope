module Dashboard
  module Settings
    # SLA policies (spec 029). Index shows a card per policy; the two-step form creates and edits.
    class SlaPoliciesController < BaseController
      PAST_PERIODS = 6

      before_action :set_policy, only: %i[show edit update destroy]

      def index
        @policies = policy_scope(SlaPolicy).order(:name).to_a
        @evaluations = @policies.to_h { [ it.id, Sla::Evaluation.new(it, period: it.current_period) ] }
        @groups = Current.account.check_groups.ordered.to_a if policy(SlaPolicy).create?
      end

      def show
        authorize @policy
        @evaluation = Sla::Evaluation.new(@policy, period: @policy.current_period)
        @past = @policy.previous_periods(PAST_PERIODS).map { Sla::Evaluation.new(@policy, period: it) }
      end

      def new
        @policy = Current.account.sla_policies.build(target_percent: 99.9, warning_percent: 99.95)
        authorize @policy
        @groups = Current.account.check_groups.ordered.to_a
      end

      def create
        @policy = Current.account.sla_policies.build(policy_params)
        authorize @policy
        Current.account.plan_gate.check!(:sla_policies)
        if @policy.save
          redirect_to settings_sla_policies_path, notice: t(".success", name: @policy.name), status: :see_other
        else
          @groups = Current.account.check_groups.ordered.to_a
          render :new, status: :unprocessable_content
        end
      end

      def edit
        authorize @policy
        @groups = Current.account.check_groups.ordered.to_a
      end

      # Kept but read-only without the plan feature (spec 031).
      def update
        authorize @policy
        Current.account.plan_gate.check!(:sla_policies)
        if @policy.update(policy_params)
          redirect_to settings_sla_policy_path(@policy), notice: t(".success"), status: :see_other
        else
          @groups = Current.account.check_groups.ordered.to_a
          render :edit, status: :unprocessable_content
        end
      end

      def destroy
        authorize @policy
        @policy.destroy!
        redirect_to settings_sla_policies_path, notice: t(".success", name: @policy.name), status: :see_other
      end

      private

      def set_policy
        @policy = policy_scope(SlaPolicy).find(params[:id])
      end

      # Group ids are filtered to the workspace; an unknown id is dropped.
      def policy_params
        attrs = params.expect(sla_policy: [ :name, :target_percent, :warning_percent, :period, :covers_all, { check_group_ids: [] } ])
        if attrs.key?(:check_group_ids)
          attrs[:check_group_ids] = Current.account.check_groups.where(id: attrs[:check_group_ids].compact_blank).pluck(:id)
        end
        attrs
      end
    end
  end
end
