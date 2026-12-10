module Dashboard
  # Monitors: list, create, edit, delete (spec 004). Nothing runs them until spec 005.
  class ChecksController < BaseController
    PERIODS = { "24h" => 1.day, "7d" => 7.days, "30d" => 30.days, "365d" => 365.days }.freeze
    GROUPED_LIMIT = 500

    before_action :set_check, only: %i[show edit update destroy]

    # ::Checks, because Dashboard::Checks (pause and bulk controllers) would be found first.
    # Spec 025: rows show their group and tags (preloaded), and group_by=group shows sections without pagination,
    # up to GROUPED_LIMIT monitors.
    def index
      scope = policy_scope(Check)
      @filter = ::Checks::FilterQuery.new(scope, params)
      load_list(@filter.call.includes(:check_group, :tags))
      @any_checks = @checks.any? || @filter.filtered? && scope.exists?
      @uptimes = Monitoring::BulkUptime.new.call(@checks, (Time.current - 1.day)...Time.current)
      @groups = Current.account.check_groups.ordered.to_a
      @tags = Current.account.tags.ordered.to_a
    end

    # Monitor page (spec 008). Every number is computed here; components and views run no queries.
    def show
      @series = ::Checks::ResponseTimeSeriesQuery.new(@check, params[:range].presence_in(::Checks::ResponseTimeSeriesQuery::RANGES) || "24h")
      return render(partial: "response_time", locals: { check: @check, series: @series }) if turbo_frame_request_id == "response_time"

      now = Time.current
      calculator = Monitoring::UptimeCalculator.new(@check, now: now)
      ranges = PERIODS.values.map { |length| (now - length)...now }
      @periods = PERIODS.keys.zip(ranges, calculator.percents(ranges)).map do |key, range, percent|
        { label: t(".periods.#{key}"), percent: percent, incidents: calculator.incidents_count(range) }
      end
      @days = ::Checks::DailyUptimeQuery.new.call(@check, now: now, calculator: calculator)
      @incidents = @check.incidents.recent_first.limit(5).to_a
    end

    # Without a known kind: the type picker (spec 011).
    def new
      authorize Current.account.checks.new
      type = Monitoring::CheckTypes.find(params[:kind])
      return render(:picker) unless type

      @check = Current.account.checks.new(kind: type.key)
      @selected_channel_ids = [ Current.membership.email_alert_channel&.id ].compact
    end

    # A missing kind means http, as before spec 011. An unknown kind shows the picker.
    def create
      authorize Current.account.checks.new
      return render(:picker, status: :unprocessable_content) unless Monitoring::CheckTypes.find(check_params[:kind] || "http")

      @check = Monitoring::CreateCheck.new(account: Current.account, params: check_params, user: Current.user,
                                           alert_channel_ids: alert_channel_ids, channel_rules: channel_rules).call
      @selected_channel_ids = submitted_channel_ids

      if @check.persisted?
        redirect_to check_path(@check), notice: t(".success"), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
      @selected_channel_ids = @check.alert_channel_ids
    end

    def update
      @check.assign_attributes(check_params.except(:kind))
      @check.reschedule_for_new_interval if @check.interval_seconds_changed?
      @selected_channel_ids = submitted_channel_ids || @check.alert_channel_ids

      if save_with_channels
        redirect_to check_path(@check), notice: t(".success"), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      Monitoring::DestroyCheck.new(@check).call
      redirect_to checks_path, notice: t(".success"), status: :see_other
    end

    private

    # Grouped: every match on one page, unless there are more than GROUPED_LIMIT. Otherwise 25 per page.
    def load_list(listed)
      @grouped = params[:group_by] == "group"
      @too_many_to_group = @grouped && listed.count > GROUPED_LIMIT
      @grouped = false if @too_many_to_group
      if @grouped
        @checks = listed.to_a
      else
        @pagy, @checks = pagy(:offset, listed, limit: 25)
        @checks = @checks.to_a
      end
    end

    def set_check
      @check = authorize Current.account.checks.find(params[:id])
    end

    # Loaded only when the form renders, not before a redirect. Only email channels show their
    # member's address (spec 017 adds chat channels).
    def form_alert_channels
      @form_alert_channels ||= Current.account.alert_channels.ordered.to_a.tap do |channels|
        ActiveRecord::Associations::Preloader.new(records: channels.select(&:email?), associations: { membership: :user }).call
      end
    end
    helper_method :form_alert_channels

    # { channel_id => { delay_minutes:, repeat_minutes: } }: saved rules, then the submitted ones after an error (spec 019).
    def form_channel_rules
      saved = @check.persisted? ? @check.check_alert_channels.to_h { [ it.alert_channel_id, { delay_minutes: it.delay_minutes, repeat_minutes: it.repeat_minutes } ] } : {}
      submitted = channel_rules.to_h { |id, raw| [ id.to_i, Alerting::SyncCheckChannels.rule(raw) ] }
      saved.merge(submitted) { |_, old, new| old.merge(new) }
    end
    helper_method :form_channel_rules

    # Submitted delay and repeat per channel id. Values are checked against allow lists in SyncCheckChannels.
    def channel_rules
      raw = params.dig(:check, :channel_rules)
      return {} unless raw.respond_to?(:each_pair)

      raw.each_pair.to_h { |id, rule| [ id.to_s, rule.respond_to?(:permit) ? rule.permit(:delay_minutes, :repeat_minutes).to_h : {} ] }
    end

    def save_with_channels
      Check.transaction do
        saved = @check.save
        Alerting::SyncCheckChannels.new(@check, alert_channel_ids, rules: channel_rules).call if saved && !alert_channel_ids.nil?
        saved
      end
    end

    # Status and scheduling columns are never user input. kind is read on create only.
    # The model keeps only the settings and secret keys of the check's type.
    def check_params
      params.expect(check: [ :kind, :target, :name, :interval_seconds, :timeout_seconds, :ssl_expiry_reminders,
                             :domain_expiry_reminders, :check_group_id, :tag_names, { settings: {} },
                             { secret: [ :body, :auth_username, :auth_password, { headers: [ [ :name, :value ] ] } ] } ])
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
