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
    end
  end
end
