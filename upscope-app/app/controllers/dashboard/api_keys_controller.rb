module Dashboard
  # API keys on the Integrations page (spec 030). The raw key is shown once, in the Turbo Stream answer to create,
  # and is never put in the flash or the session.
  class ApiKeysController < BaseController
    def create
      authorize ApiKey
      @api_key, @raw_key = ApiKey.generate(account: Current.account, created_by: Current.user, **key_params.to_h.symbolize_keys)
      response.set_header("Cache-Control", "no-store")
      render :create, status: @api_key.persisted? ? :ok : :unprocessable_content
    end

    def destroy
      api_key = authorize Current.account.api_keys.find(params[:id])
      api_key.revoke!
      redirect_to alert_channels_path(anchor: "api-keys"), notice: t(".success", name: api_key.name), status: :see_other
    end

    private

    def key_params
      params.expect(api_key: %i[name access]).slice(:name, :access).reverse_merge(name: "", access: "read")
    end
  end
end
