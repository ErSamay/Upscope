module Api
  # Permitted monitor fields, shared by the dashboard form and the API (spec 030). Status and scheduling columns are
  # never input. The model keeps only the settings and secret keys of the monitor's kind (spec 011, 016).
  module CheckParams
    FIELDS = [ :kind, :target, :name, :interval_seconds, :timeout_seconds, :ssl_expiry_reminders,
               :domain_expiry_reminders, :check_group_id, :tag_names, { settings: {} },
               { secret: [ :body, :auth_username, :auth_password, { headers: [ [ :name, :value ] ] } ] } ].freeze

    # The API body uses group_id and tags; the model uses check_group_id and tag_names.
    def self.from_api(params)
      raw = params.expect(monitor: [ *FIELDS.grep(Symbol), :group_id, { tags: [] }, *FIELDS.grep(Hash) ])
      raw[:check_group_id] = raw.delete(:group_id) if raw.key?(:group_id)
      raw[:tag_names] = Array(raw.delete(:tags)).join(",") if raw.key?(:tags)
      raw
    end
  end
end
