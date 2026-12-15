module Dashboard
  # Status page builder and list (spec 021). Edit has two tabs: Monitors, and Settings (spec 022).
  class StatusPagesController < BaseController
    before_action :set_page, only: %i[edit update destroy]

    def index
      authorize StatusPage
      @pages = policy_scope(StatusPage).order(Arel.sql("lower(name)"), :id).to_a
      @counts = StatusPageCheck.where(status_page_id: @pages.map(&:id)).group(:status_page_id).count
    end

    def new
      @page = authorize Current.account.status_pages.new
    end

    def create
      @page = authorize Current.account.status_pages.new(page_params)
      Current.account.plan_gate.check!(:status_pages)
      if @page.save
        redirect_to status_pages_path, notice: t(".success"), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
      @tab = tab
    end

    def update
      @tab = tab
      if @page.update(page_params)
        redirect_to(@tab == "settings" ? edit_status_page_path(@page, tab: "settings") : status_pages_path,
                    notice: t(".success"), status: :see_other)
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      @page.destroy!
      redirect_to status_pages_path, notice: t(".success"), status: :see_other
    end

    private

    def set_page
      @page = authorize Current.account.status_pages.find(params[:id])
    end

    def tab
      params[:tab] == "settings" ? "settings" : "monitors"
    end

    # A blank password keeps the current one (has_secure_password ignores blank values).
    def page_params
      params.expect(status_page: [ :name, :slug, :show_uptime, :show_incidents,
                                   :logo, :remove_logo, :accent_color, :theme, :homepage_url, :footer_text, :show_branding,
                                   :density, :alignment, :custom_domain, :password_enabled, :password, :search_indexing,
                                   :subscriptions_enabled, :subscriber_delay_minutes, :show_groups,
                                   { status_page_checks_attributes: [ %i[id check_id display_name position _destroy] ] } ])
    end
  end
end
