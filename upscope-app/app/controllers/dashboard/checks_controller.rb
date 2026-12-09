module Dashboard
  # Monitors: list, create, edit, delete (spec 004). Nothing runs them until spec 005.
  class ChecksController < BaseController
    before_action :set_check, only: %i[edit update destroy]
    before_action :set_alert_channels, only: %i[new create edit update]

    def index
      @pagy, @checks = pagy(:offset, policy_scope(Check).ordered, limit: 25)
    end

    def new
      @check = authorize Current.account.checks.new
      @selected_channel_ids = [ Current.membership.email_alert_channel&.id ].compact
    end

    def create
      authorize Current.account.checks.new
      @check = Monitoring::CreateCheck.new(account: Current.account, params: check_params, user: Current.user,
                                           alert_channel_ids: alert_channel_ids).call
      @selected_channel_ids = submitted_channel_ids

      if @check.persisted?
        redirect_to checks_path, notice: t(".success"), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
      @selected_channel_ids = @check.alert_channel_ids
    end

    def update
      @check.assign_attributes(check_params)
      @check.reschedule_for_new_interval if @check.interval_seconds_changed?
      @selected_channel_ids = submitted_channel_ids || @check.alert_channel_ids

      if save_with_channels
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

    def set_alert_channels
      @alert_channels = Current.account.alert_channels.includes(membership: :user).ordered
    end

    def save_with_channels
      Check.transaction do
        saved = @check.save
        Alerting::SyncCheckChannels.new(@check, alert_channel_ids).call if saved && !alert_channel_ids.nil?
        saved
      end
    end

    # kind, status and scheduling columns are never user input.
    def check_params
      params.expect(check: %i[target name interval_seconds timeout_seconds])
    end

    # nil when the form did not send the field at all. Foreign ids are dropped by Alerting::SyncCheckChannels.
    def alert_channel_ids
      ids = params.dig(:check, :alert_channel_ids)
      ids.is_a?(Array) ? ids.map(&:to_s) : nil
    end

    # For showing the boxes again after a validation error.
    def submitted_channel_ids
      alert_channel_ids&.filter_map { |id| Integer(id, exception: false) }
    end
  end
end
