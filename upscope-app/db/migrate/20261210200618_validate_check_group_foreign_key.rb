# Second step of the checks.check_group_id foreign key (spec 025).
class ValidateCheckGroupForeignKey < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :checks, :check_groups
  end
end
