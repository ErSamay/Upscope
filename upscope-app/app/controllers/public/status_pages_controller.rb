module Public
  # The public status page (specs 021 and 022). Not under ApplicationController: no browser check, no session, no login.
  # Open pages: fragment cached (see the view) and HTTP cacheable for 30 seconds.
  # Protected pages: a password form until the visitor has the access cookie, and never cached publicly.
  class StatusPagesController < ActionController::Base
    include StatusPageLookup

    layout "public"

    rate_limit to: 120, within: 1.minute, store: RATE_LIMIT_STORE, with: -> { head :too_many_requests }, except: :not_found

    rescue_from ActiveRecord::RecordNotFound, with: :not_found

    def show
      @page = find_status_page
      no_index unless @page.indexable?
      return render_password unless access_granted?(@page)

      @page.protected? ? private_no_store : expires_in(30.seconds, public: true)
      Time.use_zone(@page.account.timezone) { render :show }
    end

    # Unknown slugs, and every other path on a custom domain.
    def not_found
      @page = nil
      render :not_found, status: :not_found
    end

    private

    def render_password
      private_no_store
      render :password
    end
  end
end
