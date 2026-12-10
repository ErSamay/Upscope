class AddMonthlyReportsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :monthly_report_enabled, :boolean, null: false, default: true
    # Filled for existing users by the rake task reports:backfill_tokens (spec 028).
    add_column :users, :report_unsubscribe_token, :string
  end
end
