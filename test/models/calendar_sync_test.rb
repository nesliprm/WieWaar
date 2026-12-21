require "test_helper"

class CalendarSyncTest < ActiveSupport::TestCase
  test "valid with a kind and a calendar id" do
    sync = CalendarSync.new(kind: "vakanties", google_calendar_id: "abc@group.calendar.google.com")
    assert sync.valid?
    assert sync.vakanties?
  end

  test "rejects an unknown kind" do
    sync = CalendarSync.new(kind: "privé", google_calendar_id: "abc@group.calendar.google.com")
    assert_not sync.valid?
  end

  test "allows only one calendar per kind" do
    CalendarSync.create!(kind: "ticketdienst", google_calendar_id: "one@group.calendar.google.com")
    duplicate = CalendarSync.new(kind: "ticketdienst", google_calendar_id: "two@group.calendar.google.com")
    assert_not duplicate.valid?
  end
end
