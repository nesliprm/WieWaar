# A day when Viv gives chair massages at the office.
# Filled from the "Viv stoelmassage" calendar event (later by the Google sync).
class Stoelmassage < ApplicationRecord
  validates :date, presence: true, uniqueness: true
  validates :google_event_id, presence: true

  scope :on, ->(date) { where(date: date) }
end
