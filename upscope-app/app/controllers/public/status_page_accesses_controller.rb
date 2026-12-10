module Public
  # Password gate of a protected status page (spec 022). The right password sets an encrypted, HttpOnly,
  # SameSite=Lax cookie (Secure in production) for 30 days, bound to the current password.
  # No forgery token: it would need a session, and public pages use none. A forged post can only log a
  # visitor into a page whose password the forger already knows.
  class StatusPageAccessesController < ActionController::Base
    include StatusPageLookup

    COOKIE_DAYS = 30

    layout "public"
    skip_forgery_protection

    rate_limit to: 10, within: 5.minutes, store: RATE_LIMIT_STORE,
               by: -> { "#{request.remote_ip}:#{params[:slug] || request.host}" }, with: -> { refuse(:too_many) }

    rescue_from ActiveRecord::RecordNotFound, with: -> { render "public/status_pages/not_found", status: :not_found }

    def create
      @page = find_status_page
      return redirect_to(status_page_home_path(@page), status: :see_other) unless @page.protected?

      if @page.authenticate_password(params[:password].to_s)
        cookies.encrypted[access_cookie_name(@page)] = {
          value: @page.access_token, expires: COOKIE_DAYS.days, httponly: true, same_site: :lax,
          secure: Rails.env.production? || request.ssl?
        }
        redirect_to status_page_home_path(@page), status: :see_other
      else
        refuse(:wrong)
      end
    end

    private

    def refuse(reason)
      @page ||= find_status_page
      @error = t("public.status_pages.password.#{reason}")
      private_no_store
      no_index
      render "public/status_pages/password", status: reason == :too_many ? :too_many_requests : :unprocessable_content
    end
  end
end
