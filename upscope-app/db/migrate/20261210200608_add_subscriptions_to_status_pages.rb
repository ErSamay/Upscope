# Subscriber settings on status pages (spec 023).
class AddSubscriptionsToStatusPages < ActiveRecord::Migration[8.1]
  def change
    add_column :status_pages, :subscriptions_enabled, :boolean, null: false, default: true
    add_column :status_pages, :subscriber_delay_minutes, :integer, null: false, default: 5
  end
end
