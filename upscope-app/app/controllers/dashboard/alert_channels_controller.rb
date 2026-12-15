module Dashboard
  # Integrations & API page (spec 017): alert channels of the account.
  # Email channels are made per member (spec 007); here they only change their events.
  class AlertChannelsController < BaseController
    include IntegrationsPage

    before_action :set_channel, only: %i[edit update destroy]

    def index
      authorize AlertChannel
      load_integrations_page
    end

    def new
      type = addable_type(params[:kind])
      return redirect_to(alert_channels_path, status: :see_other) if type.nil? || type.key == "telegram"

      @channel = authorize Current.account.alert_channels.new(kind: type.key, name: t(type.label_key))
      @attach_to_all = true
    end

    def create
      type = addable_type(params.dig(:alert_channel, :kind))
      return redirect_to(alert_channels_path, status: :see_other) if type.nil?

      @channel = authorize Current.account.alert_channels.new(kind: type.key)
      Current.account.plan_gate.check!(:webhooks) if @channel.webhook?
      return create_telegram if @channel.telegram?

      @channel.assign_attributes(channel_params)
      @attach_to_all = params.dig(:alert_channel, :attach_to_all) == "1"
      if save_and_attach
        redirect_to alert_channels_path, notice: t(".success", kind: t(type.label_key)), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @channel.update(channel_params)
        redirect_to alert_channels_path, notice: t(".success"), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      @channel.destroy!
      redirect_to alert_channels_path, notice: t(".success"), status: :see_other
    end

    private

    def set_channel
      @channel = authorize Current.account.alert_channels.find(params[:id])
    end

    # Email channels are not added here, and Telegram needs the bot.
    def addable_type(kind)
      type = Alerting::ChannelTypes.find(kind)
      return nil if type.nil? || type.key == "email"
      return nil if type.key == "telegram" && !Alerting::Telegram.configured?

      type
    end

    def create_telegram
      @channel.assign_attributes(name: t("alerting.types.telegram.label"), link_code: AlertChannel.generate_link_code,
                                 link_code_expires_at: AlertChannel::LINK_CODE_TTL.from_now)
      @channel.save!
      redirect_to edit_alert_channel_path(@channel), status: :see_other
    end

    def save_and_attach
      AlertChannel.transaction do
        saved = @channel.save
        Alerting::AttachToAllChecks.new(@channel).call if saved && @attach_to_all
        saved
      end
    end

    # The secret only for kinds with a webhook URL; the model ignores it for the others.
    def channel_params
      permitted = %i[notify_down notify_up notify_expiry]
      permitted += [ :name, { secret: [ :webhook_url, { headers: [ %i[name value] ] } ] } ] unless @channel.email?
      params.fetch(:alert_channel, {}).permit(*permitted)
    end
  end
end
