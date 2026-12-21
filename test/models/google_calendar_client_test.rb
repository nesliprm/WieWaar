require "test_helper"

class GoogleCalendarClientTest < ActiveSupport::TestCase
  Api = Google::Apis::CalendarV3

  def convert(item) = GoogleCalendarClient.new.send(:to_event, item)

  test "an all-day event starts at midnight Dutch time and its end is exclusive" do
    item = Api::Event.new(id: "a", summary: "Nesli vrij", status: "confirmed",
                          start: Api::EventDateTime.new(date: Date.new(2026, 12, 21)),
                          end: Api::EventDateTime.new(date: Date.new(2026, 12, 22)))
    event = convert(item)

    assert event.all_day
    assert_equal Time.zone.parse("2026-12-21 00:00"), event.starts_at
    assert_equal Time.zone.parse("2026-12-22 00:00"), event.ends_at
    assert_equal "Nesli vrij", event.title
  end

  test "a timed event keeps its time, in Dutch time" do
    item = Api::Event.new(id: "t", summary: "Esther tandarts", status: "confirmed",
                          start: Api::EventDateTime.new(date_time: DateTime.parse("2026-12-21T09:00:00Z")),
                          end: Api::EventDateTime.new(date_time: DateTime.parse("2026-12-21T10:30:00Z")))
    event = convert(item)

    assert_not event.all_day
    assert_equal "10:00", event.starts_at.strftime("%H:%M")
    assert_equal "11:30", event.ends_at.strftime("%H:%M")
  end

  test "cancelled events are skipped" do
    assert_nil convert(Api::Event.new(id: "c", status: "cancelled"))
  end

  test "a clear error without a service account key" do
    client = GoogleCalendarClient.new
    def client.service_account_json_sources = [ nil, nil ]

    assert_raises(GoogleCalendarClient::MissingCredentials) do
      client.events("x", from: Time.current, to: 1.day.from_now)
    end
  end
end
