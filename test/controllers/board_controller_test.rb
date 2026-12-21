require "test_helper"

class BoardControllerTest < ActionDispatch::IntegrationTest
  setup do
    @nesli = Employee.create!(name: "Nesli", email: "nesli@example.com")
  end

  test "should get show" do
    get root_url
    assert_response :success
    assert_select "h2", "Wie werkt vandaag"
  end

  test "tomorrow shows tomorrow's events and duty roster" do
    tomorrow = Time.zone.tomorrow
    CalEvent.create!(employee: @nesli, google_event_id: "x", status: "afwezig", all_day: true,
                     starts_at: tomorrow.in_time_zone, ends_at: (tomorrow + 1).in_time_zone)
    Ticketdienst.create!(date: tomorrow, raw_name: "Pieter", google_event_id: "t")

    get root_url(dag: "morgen")

    assert_response :success
    assert_select ".board-header__clock", "Morgen"
    assert_select "h2", "Wie werkt morgen"
    assert_select ".zone--afwezig .zone__name", "Nesli"
    assert_select ".duty-bar__warning", "Onbekend: Pieter"
  end

  test "any date, and nonsense falls back to today" do
    get root_url(dag: "2026-12-24")
    assert_response :success

    get root_url(dag: "2026-13-45")
    assert_response :success
    assert_select "h2", "Wie werkt vandaag"
  end

  test "a cake badge on someone's birthday, also when absent" do
    @nesli.update!(birth_day: 24, birth_month: 4)
    tobias = Employee.create!(name: "Tobias", email: "tobias@example.com", birth_day: 25, birth_month: 4)
    day = Date.new(2027, 4, 24)
    CalEvent.create!(employee: @nesli, google_event_id: "v", status: "vakantie", all_day: true,
                     starts_at: day.in_time_zone, ends_at: (day + 1).in_time_zone)

    get root_url(dag: day.iso8601)

    assert_select ".zone--afwezig .zone__person", text: /Nesli/ do
      assert_select ".zone__tag-icon--birthday[aria-label=Jarig]"
    end
    assert_select ".zone__tag-icon--birthday", count: 1
    assert tobias.persisted?
  end
end
