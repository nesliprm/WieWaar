require "google/apis/calendar_v3"
require "googleauth"

# Reads events from a shared Google Calendar with the service account.
# The calendars are shared read-only with the service account's email,
# so no domain-wide delegation is needed.
#
# The service account key (the JSON file from Google Cloud) comes from:
#   - GOOGLE_SERVICE_ACCOUNT_FILE: a path to the JSON file (handy in development), or
#   - Rails credentials: google: service_account_json: |  (the JSON pasted as text)
class GoogleCalendarClient
  # One event, already in our time zone. ends_at is exclusive, also for
  # all-day events (Google's end.date is the day after the last day).
  Event = Data.define(:id, :title, :all_day, :starts_at, :ends_at)

  class MissingCredentials < StandardError; end

  def events(calendar_id, from:, to:)
    events = []
    page_token = nil
    loop do
      response = service.list_events(
        calendar_id,
        single_events: true, # recurring events come back as separate days
        time_min: from.iso8601,
        time_max: to.iso8601,
        max_results: 2500,
        page_token: page_token
      )
      events.concat(Array(response.items).filter_map { |item| to_event(item) })
      page_token = response.next_page_token
      break if page_token.nil?
    end
    events
  end

  private

  def service
    @service ||= Google::Apis::CalendarV3::CalendarService.new.tap do |service|
      service.authorization = Google::Auth::ServiceAccountCredentials.make_creds(
        json_key_io: StringIO.new(service_account_json),
        scope: Google::Apis::CalendarV3::AUTH_CALENDAR_READONLY
      )
    end
  end

  def service_account_json
    file, json = service_account_json_sources
    return File.read(file) if file.present?
    return json if json.present?

    raise MissingCredentials, "Set GOOGLE_SERVICE_ACCOUNT_FILE or google.service_account_json in the credentials"
  end

  def service_account_json_sources
    [ ENV["GOOGLE_SERVICE_ACCOUNT_FILE"], Rails.application.credentials.dig(:google, :service_account_json) ]
  end

  # Uses start/end, never originalStartTime: moved instances of recurring events exist.
  def to_event(item)
    return if item.status == "cancelled" || item.start.nil? || item.end.nil?

    all_day = item.start.date.present?
    Event.new(
      id: item.id,
      title: item.summary.to_s,
      all_day: all_day,
      starts_at: to_time(item.start, all_day),
      ends_at: to_time(item.end, all_day)
    )
  end

  def to_time(value, all_day)
    all_day ? Date.parse(value.date.to_s).in_time_zone : Time.zone.parse(value.date_time.to_s)
  end
end
