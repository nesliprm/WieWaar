class CalendarSync < ApplicationRecord
  has_many :cal_events, dependent: :delete_all

  enum :kind, {
    niet_op_kantoor: "niet_op_kantoor",
    vakanties: "vakanties",
    ticketdienst: "ticketdienst"
  }, validate: true

  validates :google_calendar_id, presence: true, uniqueness: true
  validates :kind, uniqueness: true

  scope :channel_expiring, -> { where(channel_expires_at: ..1.day.from_now) }
end
