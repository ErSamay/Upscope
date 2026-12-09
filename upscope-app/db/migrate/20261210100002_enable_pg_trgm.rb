# Trigram search for the monitors list (spec 009). Needs permission to create extensions on the database.
class EnablePgTrgm < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"
  end
end
