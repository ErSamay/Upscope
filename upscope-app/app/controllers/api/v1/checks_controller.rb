module Api
  module V1
    # Monitors over the API (spec 030). Create and update use the same services as the dashboard.
    class ChecksController < BaseController
      UPTIME_RANGES = { "24h" => 24.hours, "7d" => 7.days, "30d" => 30.days }.freeze

      before_action :set_check, only: %i[show update destroy]

      def index
        scope = Current.account.checks.includes(:tags, :check_alert_channels)
        filter = ::Checks::FilterQuery.new(scope, filter_params)
        @checks = paginate(filter.call)
      end

      def show
        now = Time.current
        @uptime = UPTIME_RANGES.transform_values { Monitoring::BulkUptime.new(now: now).call([ @check ], (now - it)...now)[@check.id] }
      end

      def create
        attributes = CheckParams.from_api(params)
        return if invalid_references?(attributes)

        @check = Monitoring::CreateCheck.new(account: Current.account, params: attributes, alert_channel_ids: alert_channel_ids).call
        return render_plan_limit(@check.errors[:base].first) if @check.errors.of_kind?(:base, :plan_limit)
        return render_validation_errors(@check) unless @check.persisted?

        render :show, status: :created
      end

      def update
        attributes = CheckParams.from_api(params)
        return if invalid_references?(attributes)

        if Monitoring::UpdateCheck.new(@check, params: attributes, alert_channel_ids: alert_channel_ids).call
          render :show
        else
          render_validation_errors(@check)
        end
      end

      def destroy
        Monitoring::DestroyCheck.new(@check).call
        head :no_content
      end

      private

      def set_check
        @check = Current.account.checks.find(params[:id])
      end

      # The API filters by tag name; the dashboard filter takes a tag id.
      def filter_params
        tag_id = params[:tag].present? ? Current.account.tags.where(name: params[:tag].to_s.downcase).pick(:id) || 0 : nil
        { q: params[:q], status: params[:status], kind: params[:kind], group_id: params[:group_id], tag_id: tag_id }
      end

      def alert_channel_ids
        ids = params.dig(:monitor, :alert_channel_ids)
        ids.is_a?(Array) ? ids.map(&:to_s) : nil
      end

      # Ids in the body must belong to the workspace. Unknown ones are a 422 with details, not silently dropped.
      def invalid_references?(attributes)
        details = {}
        group_id = attributes[:check_group_id]
        if group_id.present? && !Current.account.check_groups.exists?(id: Integer(group_id.to_s, exception: false))
          details[:group_id] = [ I18n.t("api.errors.unknown_id") ]
        end
        ids = alert_channel_ids
        if ids && (ids.map { Integer(it, exception: false) } - Current.account.alert_channels.where(id: ids.grep(/\A\d+\z/)).pluck(:id)).any?
          details[:alert_channel_ids] = [ I18n.t("api.errors.unknown_id") ]
        end
        return false if details.empty?

        render_validation_errors(details)
        true
      end
    end
  end
end
