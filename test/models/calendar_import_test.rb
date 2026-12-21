require "test_helper"

class CalendarImportTest < ActiveSupport::TestCase
  # Stands in for GoogleCalendarClient: returns the events it was given.
  class FakeClient
    attr_reader :calls

    def initialize(events) = (@events = events; @calls = [])

    def events(calendar_id, from:, to:)
      @calls << [ calendar_id, from, to ]
      @events
    end
  end

  setup do
    @today = Date.new(2026, 12, 21)
    %w[Nesli Tobias Esther Willem-Jan Wouter].each do |name|
      Employee.create!(name:, email: "#{name.downcase}@example.com")
    end
  end

  def all_day(id, title, first: @today, days: 1)
    GoogleCalendarClient::Event.new(id:, title:, all_day: true,
                                    starts_at: first.in_time_zone, ends_at: (first + days).in_time_zone)
  end

  def timed(id, title, from, to)
    GoogleCalendarClient::Event.new(id:, title:, all_day: false,
                                    starts_at: Time.zone.parse("#{@today} #{from}"),
                                    ends_at: Time.zone.parse("#{@today} #{to}"))
  end

  def import(kind, events)
    calendar = CalendarSync.find_or_create_by!(kind:) { |c| c.google_calendar_id = "#{kind}@group.calendar.google.com" }
    CalendarImport.new(calendar, client: FakeClient.new(events), today: @today).run
  end

  def status_of(name, at)
    Employee.find_by!(name:).statuses_at(Time.zone.parse("#{@today} #{at}"))
  end

  test "Niet op kantoor: thuis, working hours, appointments and vrij" do
    result = import(:niet_op_kantoor, [
      all_day("1", "Nesli werkt thuis"),
      all_day("2", "Tobias 7-15"),
      timed("3", "Esther tandarts", "10:00", "11:30"),
      all_day("4", "wouter Vrij"),
      all_day("5", "Pieter vrij")
    ])

    assert_equal [ "thuis" ], status_of("Nesli", "12:00")
    assert_equal [ "kantoor" ], status_of("Tobias", "12:00")
    assert_equal [ "kantoor" ], status_of("Esther", "09:59")
    assert_equal [ "afwezig" ], status_of("Esther", "10:30")
    assert_equal [ "kantoor" ], status_of("Esther", "11:30")
    assert_equal [ "afwezig" ], status_of("Wouter", "12:00")
    assert_equal 3, result.stored
    assert_equal [ "Pieter vrij" ], result.unknown
  end

  test "a new run replaces the calendar's events, so deleted events disappear" do
    import(:niet_op_kantoor, [ all_day("1", "Nesli vrij"), all_day("2", "Tobias ziek") ])
    import(:niet_op_kantoor, [ all_day("1", "Nesli werkt thuis") ])

    assert_equal [ "thuis" ], status_of("Nesli", "12:00")
    assert_equal [ "kantoor" ], status_of("Tobias", "12:00")
  end

  test "events from another calendar are left alone" do
    import(:vakanties, [ all_day("v1", "Wouter vakantie Rome") ])
    import(:niet_op_kantoor, [])

    assert_equal [ "vakantie" ], status_of("Wouter", "12:00")
  end

  test "Vakanties: multi-day holidays, the stoelmassage, and timed events are ignored" do
    import(:vakanties, [
      all_day("1", "Wouter vakantie Thailand", first: @today - 3, days: 10),
      timed("2", "Viv Stoelmassage", "09:30", "12:30"),
      timed("3", "Nesli overleg", "10:00", "11:00")
    ])

    assert_equal [ "vakantie" ], status_of("Wouter", "12:00")
    assert_equal [ "kantoor" ], status_of("Nesli", "10:30")
    assert Stoelmassage.on(@today).exists?
  end

  test "a moved stoelmassage leaves its old date" do
    import(:vakanties, [ timed("viv", "Viv Stoelmassage", "09:30", "12:30") ])
    moved = GoogleCalendarClient::Event.new(id: "viv", title: "Viv Stoelmassage", all_day: false,
                                            starts_at: Time.zone.parse("#{@today + 2} 09:30"),
                                            ends_at: Time.zone.parse("#{@today + 2} 12:30"))
    import(:vakanties, [ moved ])

    assert_equal [ @today + 2 ], Stoelmassage.where(date: @today..).pluck(:date)
  end

  test "Ticketdienst: first two names, edits replace the day, unknown names stay visible" do
    import(:ticketdienst, [ all_day("t1", "Nesli + Tobias") ])
    result = import(:ticketdienst, [ all_day("t1", "Willem-Jan + Pieter + Nesli") ])

    rows = Ticketdienst.on(@today).order(:raw_name)
    assert_equal %w[Pieter Willem-Jan], rows.map(&:raw_name)
    assert_nil rows.first.employee
    assert_equal "Willem-Jan", rows.last.employee.name
    assert_equal [ "Willem-Jan + Pieter + Nesli" ], result.unknown
  end

  test "reads a window of today and the next 7 days, and records the sync time" do
    calendar = CalendarSync.create!(kind: :ticketdienst, google_calendar_id: "t@group.calendar.google.com")
    client = FakeClient.new([])
    freeze_time do
      CalendarImport.new(calendar, client:, today: @today).run
      assert_equal Time.current, calendar.reload.last_synced_at
    end

    id, from, to = client.calls.first
    assert_equal "t@group.calendar.google.com", id
    assert_equal @today.in_time_zone, from
    assert_equal (@today + 8).in_time_zone, to
  end

  test "run_all keeps going when one calendar fails" do
    CalendarSync.create!(kind: :niet_op_kantoor, google_calendar_id: "broken")
    CalendarSync.create!(kind: :vakanties, google_calendar_id: "fine")
    client = FakeClient.new([])
    def client.events(calendar_id, **) = calendar_id == "broken" ? raise("no access") : []

    results = CalendarImport.run_all(client:, today: @today)

    assert_equal [ "vakanties" ], results.map { |r| r.calendar_sync.kind }
    assert_nil CalendarSync.find_by!(kind: :niet_op_kantoor).last_synced_at
  end
end
