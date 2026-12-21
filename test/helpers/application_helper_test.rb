require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  def calendar(synced_at) = CalendarSync.new(last_synced_at: synced_at)

  test "shows the time of the oldest sync" do
    travel_to Time.zone.parse("2026-12-21 16:00") do
      calendars = [ calendar(Time.zone.parse("2026-12-21 15:55")), calendar(Time.zone.parse("2026-12-21 15:50")) ]
      assert_equal "Laatst bijgewerkt om 15:50", last_synced_text(calendars)
    end
  end

  test "adds the date when the sync is not from today" do
    travel_to Time.zone.parse("2026-12-21 08:00") do
      assert_equal "Laatst bijgewerkt op 20 december om 17:05",
                   last_synced_text([ calendar(Time.zone.parse("2026-12-20 17:05")) ])
    end
  end

  test "nothing when a calendar never synced or there are none" do
    assert_nil last_synced_text([ calendar(Time.current), calendar(nil) ])
    assert_nil last_synced_text([])
  end
end
