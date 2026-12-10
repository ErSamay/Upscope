module Alerting
  # Decides, for a new incident, whether it alerts normally or belongs to an alert storm (spec 020).
  # Returns :normal or :suppressed.
  #
  # Everything runs inside one transaction holding pg_advisory_xact_lock(account id), so incidents that open at the
  # same moment are counted one at a time per account: exactly one storm, never two. The lock ends with the transaction.
  class StormGuard
    def self.lock(account_id)
      # execute, not select_value: the function returns void, which Rails has no type for.
      ActiveRecord::Base.connection.execute(ActiveRecord::Base.sanitize_sql_array([ "SELECT pg_advisory_xact_lock(?)", account_id ]))
    end

    def initialize(incident)
      @incident = incident
      @account = incident.account
    end

    def call
      return :suppressed if @incident.alert_storm_id
      return :normal unless @account.storm_protection_enabled?

      storm = Incident.transaction do
        self.class.lock(@account.id)
        join_active_storm || open_storm
      end
      storm ? :suppressed : :normal
    end

    private

    def join_active_storm
      storm = @account.alert_storms.active.first
      return nil if storm.nil?

      @incident.update_columns(alert_storm_id: storm.id)
      storm.update!(last_incident_at: Time.current, incidents_count: storm.incidents_count + 1)
      storm
    end

    # Nil while the window holds fewer incidents than the threshold.
    def open_storm
      now = Time.current
      window = @account.incidents.where(created_at: (now - @account.storm_window_seconds.seconds)..)
      return nil if window.count < threshold

      storm = @account.alert_storms.create!(started_at: window.minimum(:created_at), last_incident_at: now)
      attached = window.where(alert_storm_id: nil).update_all(alert_storm_id: storm.id)
      storm.update!(incidents_count: attached)
      ActiveRecord.after_all_transactions_commit { DispatchStorm.new(storm, :storm_started).call }
      storm
    end

    def threshold
      return @account.storm_threshold_value if @account.storm_threshold_type == "count"

      @account.storm_threshold_for(@account.checks.where.not(status: "paused").count)
    end
  end
end
