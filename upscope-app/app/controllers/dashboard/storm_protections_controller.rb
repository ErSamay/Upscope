module Dashboard
  # Alert storm protection settings card on the Integrations page (spec 020).
  class StormProtectionsController < BaseController
    include IntegrationsPage

    def update
      @storm_account = Current.account
      authorize @storm_account, policy_class: StormProtectionPolicy
      if @storm_account.update(storm_params)
        redirect_to alert_channels_path, notice: t(".success"), status: :see_other
      else
        load_integrations_page
        render "dashboard/alert_channels/index", status: :unprocessable_content
      end
    end

    private

    def storm_params
      params.expect(account: %i[storm_protection_enabled storm_threshold_type storm_threshold_value storm_window_seconds])
    end
  end
end
