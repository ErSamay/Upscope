# Status pages can show their services in sections by monitor group (spec 025).
class AddShowGroupsToStatusPages < ActiveRecord::Migration[8.1]
  def change
    add_column :status_pages, :show_groups, :boolean, null: false, default: false
  end
end
