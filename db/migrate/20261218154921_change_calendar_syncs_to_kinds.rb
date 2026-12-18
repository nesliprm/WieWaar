class ChangeCalendarSyncsToKinds < ActiveRecord::Migration[8.1]
  def change
    add_column :calendar_syncs, :kind, :string, null: false
    add_index :calendar_syncs, :kind, unique: true

    remove_reference :calendar_syncs, :employee, null: true, foreign_key: true, index: { unique: true }
  end
end