module Public
  # "Turn off monthly reports" from the email (spec 028). GET shows a button only; POST turns reports off.
  # Mail clients send the RFC 8058 one-click POST without a CSRF token.
  class ReportUnsubscribesController < ApplicationController
    layout "auth"

    skip_forgery_protection only: :create
    before_action :set_user

    def show; end

    def create
      @user.update!(monthly_report_enabled: false)
      render :done
    end

    private

    def set_user
      token = params[:token].to_s
      @user = User.find_by(report_unsubscribe_token: token) if token.length == 32
      render :invalid, status: :not_found unless @user
    end
  end
end
