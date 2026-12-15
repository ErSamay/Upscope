module Dashboard
  # Loads what the Integrations page shows (spec 017), so a failed settings save (spec 020) can render it again.
  module IntegrationsPage
    private

    def load_integrations_page
      @channels = policy_scope(AlertChannel).ordered.to_a
      # Only email channels show their member's address.
      ActiveRecord::Associations::Preloader.new(records: @channels.select(&:email?), associations: { membership: :user }).call
      @monitor_counts = CheckAlertChannel.where(alert_channel_id: @channels.map(&:id)).group(:alert_channel_id).count
      @storm_account ||= Current.account
      load_api_keys
    end

    # Spec 030. Revoked keys stay listed, greyed. created_by of a removed member shows as "Former member".
    def load_api_keys
      return @api_keys = nil unless policy(ApiKey).index?

      @api_keys = policy_scope(ApiKey).newest_first.includes(:created_by).to_a
      @member_user_ids = Current.account.memberships.pluck(:user_id).to_set
    end
  end
end
