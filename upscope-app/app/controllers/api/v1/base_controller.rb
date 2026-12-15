module Api
  module V1
    # The public JSON API (spec 030). A Bearer key sets Current.account; every record loads through it.
    # Pundit is not used: access is the key's account plus its read or write level.
    class BaseController < ActionController::API
      include Pagy::Method

      AUTH_FAILURES_PER_MINUTE = 20
      MAX_PER_PAGE = 100

      wrap_parameters false

      rescue_from ActiveRecord::RecordNotFound, with: -> { render_error(:not_found) }
      rescue_from ActionController::ParameterMissing, ActionDispatch::Http::Parameters::ParseError,
                  ActionController::BadRequest, with: -> { render_error(:bad_request) }
      rescue_from Plans::LimitReached, with: ->(error) { render_plan_limit(error.message) }

      before_action :authenticate!
      rate_limit to: 120, within: 1.minute, by: -> { Current.api_key.id }, name: "api", store: RATE_LIMIT_STORE,
                 with: -> { rate_limited }
      before_action :require_write!, unless: -> { request.get? || request.head? }
      around_action :tag_logs
      after_action { Current.api_key.touch_last_used! }

      private

      def authenticate!
        return rate_limited if auth_failures >= AUTH_FAILURES_PER_MINUTE

        api_key = Api::Authenticator.new(request.authorization).call
        return failed_authentication if api_key.nil?

        Current.api_key = api_key
        Current.account = api_key.account
        Current.user = nil
      end

      def require_write!
        render_error(:forbidden) unless Current.api_key.write?
      end

      def tag_logs(&)
        Rails.logger.respond_to?(:tagged) ? Rails.logger.tagged("api_key_id=#{Current.api_key.id}", &) : yield
      end

      def auth_failure_key = "api-auth-fail:#{request.remote_ip}"

      def auth_failures
        RATE_LIMIT_STORE.read(auth_failure_key, raw: true).to_i
      end

      def failed_authentication
        RATE_LIMIT_STORE.increment(auth_failure_key, 1, expires_in: 1.minute)
        render_error(:unauthorized)
      end

      def rate_limited
        response.set_header("Retry-After", "60")
        render_error(:rate_limited, status: :too_many_requests)
      end

      def render_error(code, status: code, details: nil)
        error = { code: code.to_s, message: I18n.t("api.errors.#{code}") }
        error[:details] = details if details
        render json: { error: error }, status: status
      end

      # Spec 031: 403 plan_limit with the plan's message.
      def render_plan_limit(message)
        render json: { error: { code: "plan_limit", message: message } }, status: :forbidden
      end

      def render_validation_errors(record_or_errors)
        errors = record_or_errors.respond_to?(:errors) ? record_or_errors.errors.to_hash : record_or_errors
        render_error(:validation_failed, status: :unprocessable_content, details: errors)
      end

      # @pagy and the page of records. per_page is clamped to 1..100; a page past the end is empty.
      def paginate(scope)
        per_page = Integer(params[:per_page].to_s, exception: false)&.clamp(1, MAX_PER_PAGE) || 25
        page = Integer(params[:page].to_s, exception: false)&.clamp(1, nil) || 1
        @pagy, records = pagy(:offset, scope, limit: per_page, page: page)
        records.to_a
      end
    end
  end
end
