class AddIndexToUsersReportUnsubscribeToken < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :users, :report_unsubscribe_token, unique: true, algorithm: :concurrently
  end
end
