module Dashboard
  # Monitors: list, create, edit, delete (spec 004). Nothing runs them until spec 005.
  class ChecksController < BaseController
    before_action :set_check, only: %i[edit update destroy]

    def index
      @pagy, @checks = pagy(:offset, policy_scope(Check).ordered, limit: 25)
    end

    def new
      @check = authorize Current.account.checks.new
    end

    def create
      authorize Current.account.checks.new
      @check = Monitoring::CreateCheck.new(account: Current.account, params: check_params).call

      if @check.persisted?
        redirect_to checks_path, notice: t(".success"), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      @check.assign_attributes(check_params)
      @check.reschedule_for_new_interval if @check.interval_seconds_changed?

      if @check.save
        redirect_to checks_path, notice: t(".success"), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      Monitoring::DestroyCheck.new(@check).call
      redirect_to checks_path, notice: t(".success"), status: :see_other
    end

    private

    def set_check
      @check = authorize Current.account.checks.find(params[:id])
    end

    # kind, status and scheduling columns are never user input.
    def check_params
      params.expect(check: %i[target name interval_seconds timeout_seconds])
    end
  end
end
