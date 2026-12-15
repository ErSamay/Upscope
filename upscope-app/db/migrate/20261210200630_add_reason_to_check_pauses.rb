class AddReasonToCheckPauses < ActiveRecord::Migration[8.1]
  def change
    add_column :check_pauses, :reason, :string, null: false, default: "user"
  end
end
