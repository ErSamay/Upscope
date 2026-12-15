module Dashboard
  # Maintenance windows (spec 024): list, create, edit, delete. Saving applies windows at once instead of at the
  # next minute, so a window that should be running starts now and a removed one ends now.
  class MaintenanceWindowsController < BaseController
    before_action :set_window, only: %i[edit update destroy]

    def index
      authorize MaintenanceWindow
      @windows = policy_scope(MaintenanceWindow).order(Arel.sql("lower(name)"), :id).to_a
      @counts = MaintenanceWindowCheck.where(maintenance_window_id: @windows.map(&:id)).group(:maintenance_window_id).count
    end

    def new
      @window = authorize Current.account.maintenance_windows.new(
        kind: "once", time_zone: Current.account.timezone, applies_to_all: true, duration_minutes: 60,
        starts_on: Time.current.in_time_zone(Current.account.timezone).to_date + 1, start_time: "02:00"
      )
    end

    def create
      @window = authorize Current.account.maintenance_windows.new(window_params)
      Current.account.plan_gate.check!(:maintenance_windows)
      if @window.save
        apply_now
        redirect_to maintenance_windows_path, notice: t(".success"), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit; end

    # Spec 031: windows stay, but cannot be switched on without the plan feature.
    def update
      @window.assign_attributes(window_params)
      Current.account.plan_gate.check!(:maintenance_windows) if @window.enabled? && @window.enabled_changed?
      if @window.save
        apply_now
        redirect_to maintenance_windows_path, notice: t(".success"), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      @window.destroy!
      apply_now
      redirect_to maintenance_windows_path, notice: t(".success"), status: :see_other
    end

    private

    def set_window
      scope = Current.account.maintenance_windows
      # The form lists the chosen monitors by name; delete needs none of it.
      scope = scope.includes(maintenance_window_checks: :check) unless action_name == "destroy"
      @window = authorize scope.find(params[:id])
    end

    def apply_now
      Maintenance::ApplyWindowsJob.perform_later
    end

    def window_params
      params.expect(maintenance_window: [ :name, :kind, :starts_on, :start_time, :duration_minutes, :day_of_month, :ends_on,
                                          :time_zone, :applies_to_all, :enabled, { weekdays: [] },
                                          { maintenance_window_checks_attributes: [ %i[id check_id _destroy] ] } ])
    end
  end
end
