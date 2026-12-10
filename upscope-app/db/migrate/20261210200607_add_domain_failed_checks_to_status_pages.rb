# Failed daily re-checks of a verified custom domain in a row (spec 022). Three move it back to pending.
class AddDomainFailedChecksToStatusPages < ActiveRecord::Migration[8.1]
  def change
    add_column :status_pages, :domain_failed_checks, :integer, null: false, default: 0
  end
end
