# Store every datetime column as timestamptz on PostgreSQL (spec 000 section 12, spec 002).
# Rails 8.1 still defaults to "timestamp without time zone".
ActiveSupport.on_load(:active_record_postgresqladapter) do
  self.datetime_type = :timestamptz
end
