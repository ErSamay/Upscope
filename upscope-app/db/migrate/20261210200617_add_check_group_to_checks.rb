# Spec 025. checks is a busy table: the index is built concurrently and the foreign key is added unvalidated,
# then validated in the next migration, so neither blocks writes for long.
class AddCheckGroupToChecks < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :checks, :check_group, index: { algorithm: :concurrently },
                                         foreign_key: { on_delete: :nullify, validate: false }
  end
end
