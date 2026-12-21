# Which shared calendar an event came from, so a sync can replace that
# calendar's events. Nil for demo and seed events.
class AddCalendarSyncToCalEvents < ActiveRecord::Migration[8.1]
  def change
    add_reference :cal_events, :calendar_sync, null: true, foreign_key: true
  end
end
