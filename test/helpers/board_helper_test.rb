require "test_helper"

class BoardHelperTest < ActionView::TestCase
  def event(status, all_day:, ends_at: Time.zone.parse("2026-12-21 11:30"))
    CalEvent.new(status:, all_day:, starts_at: ends_at - 1.hour, ends_at:)
  end

  test "a timed appointment shows the return time" do
    assert_equal "terug om 11:30", status_tag([ "afwezig" ], [ event("afwezig", all_day: false) ])
  end

  test "the latest return time wins when appointments overlap" do
    events = [ event("afwezig", all_day: false),
               event("afwezig", all_day: false, ends_at: Time.zone.parse("2026-12-21 14:00")) ]
    assert_equal "terug om 14:00", status_tag([ "afwezig" ], events)
  end

  test "all-day afwezig has no return time" do
    events = [ event("afwezig", all_day: true), event("afwezig", all_day: false) ]
    assert_nil status_tag([ "afwezig" ], events)
  end

  test "vakantie shows its tag" do
    assert_equal "Vakantie", status_tag([ "vakantie" ], [ event("vakantie", all_day: true) ])
  end

  test "working people have no tag" do
    assert_nil status_tag([ "kantoor" ])
  end
end
