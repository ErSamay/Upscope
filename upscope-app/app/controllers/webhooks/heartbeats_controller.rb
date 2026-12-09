module Webhooks
  # Public ping endpoint for heartbeat monitors (spec 014). No session, cookies or CSRF.
  # GET also maps to create, because many cron tools can only send GET. It reveals nothing: 404 or OK.
  class HeartbeatsController < ActionController::API
    rate_limit to: 30, within: 1.minute, by: -> { params[:token] }, store: RATE_LIMIT_STORE,
               with: -> { head :too_many_requests }

    def create
      check = Check.heartbeat.find_by(heartbeat_token: params[:token])
      return head(:not_found) if check.nil?

      # A paused monitor answers OK, so the job does not fail, but nothing is recorded.
      Monitoring::RecordHeartbeat.new(check, source_ip: request.remote_ip).call unless check.paused? || check.maintenance?
      render plain: "OK"
    end
  end
end
