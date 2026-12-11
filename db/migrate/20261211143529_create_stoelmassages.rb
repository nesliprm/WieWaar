class CreateStoelmassages < ActiveRecord::Migration[8.1]
  def change
    create_table :stoelmassages do |t|
      t.date :date, null: false
      t.string :google_event_id, null: false

      t.timestamps
    end
    add_index :stoelmassages, :date, unique: true
  end
end
