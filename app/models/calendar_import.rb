# Reads one shared Google Calendar and stores what the board needs, using
# CalendarRules. Each run reads a window of DAYS days from today and replaces
# everything this calendar stored in that window. That way deleted, moved
# and edited events (new names on Ticketdienst) need no extra code.
# Only who, when and status are stored, never titles.
class CalendarImport
  DAYS = 8 # today and the next 7 days (also for the tomorrow board later)

  # stored: rows written; unknown: titles whose name matches no employee.
  Result = Data.define(:calendar_sync, :stored, :unknown)

  def self.run_all(client: GoogleCalendarClient.new, today: Time.zone.today)
    CalendarSync.order(:kind).filter_map do |calendar_sync|
      new(calendar_sync, client:, today:).run
    rescue StandardError => error
      # One broken calendar must not stop the others; its last_synced_at stays old.
      Rails.logger.error("[CalendarImport] #{calendar_sync.kind}: #{error.class}: #{error.message}")
      Rails.error.report(error)
      nil
    end
  end

  def initialize(calendar_sync, client: GoogleCalendarClient.new, today: Time.zone.today)
    @calendar_sync = calendar_sync
    @client = client
    @from = today.in_time_zone
    @to = (today + DAYS).in_time_zone
    @stored = 0
    @unknown = []
  end

  def run
    events = @client.events(@calendar_sync.google_calendar_id, from: @from, to: @to)

    ApplicationRecord.transaction do
      send(@calendar_sync.kind, events)
      @calendar_sync.update!(last_synced_at: Time.current)
    end

    @unknown.each { |title| Rails.logger.warn("[CalendarImport] #{@calendar_sync.kind}: unknown name in #{title.inspect}") }
    Result.new(calendar_sync: @calendar_sync, stored: @stored, unknown: @unknown)
  end

  private

  def niet_op_kantoor(events)
    @calendar_sync.cal_events.overlapping(@from, @to).delete_all

    events.each do |event|
      store_status(event, CalendarRules.niet_op_kantoor(event.title))
    end
  end

  def vakanties(events)
    @calendar_sync.cal_events.overlapping(@from, @to).delete_all
    Stoelmassage.where(date: window_dates).delete_all # they only come from this calendar

    events.each do |event|
      if CalendarRules.stoelmassage?(event.title)
        dates(event).each do |date|
          Stoelmassage.find_or_create_by!(date:) { |row| row.google_event_id = event.id }
          @stored += 1
        end
      else
        store_status(event, CalendarRules.vakanties(event.title, all_day: event.all_day))
      end
    end
  end

  def ticketdienst(events)
    Ticketdienst.where(date: window_dates).delete_all

    events.each do |event|
      names = CalendarRules.ticketdienst(event.title)
      dates(event).each do |date|
        names.each do |name|
          # An unknown name is stored without employee: the board shows "Onbekend: ...".
          employee = employees[name.downcase]
          @unknown << event.title if employee.nil?
          Ticketdienst.find_or_create_by!(date:, raw_name: name) do |row|
            row.employee = employee
            row.google_event_id = event.id
          end
          @stored += 1
        end
      end
    end
    @unknown.uniq!
  end

  # result is nil (ignored), working (nothing to store) or a status.
  def store_status(event, result)
    return if result.nil? || result.working?
    return if event.ends_at <= event.starts_at # a zero-length event never shows

    employee = employees[result.name.downcase]
    return @unknown << event.title if employee.nil?

    @calendar_sync.cal_events.find_or_create_by!(employee:, google_event_id: event.id) do |row|
      row.status = result.status
      row.all_day = event.all_day
      row.starts_at = event.starts_at
      row.ends_at = event.ends_at
    end
    @stored += 1
  end

  # Match on the first name in the title, never on the event's creator
  # (Esther and Arthur create events for others).
  def employees
    @employees ||= Employee.active.index_by { |employee| employee.name.downcase }
  end

  # The days an event covers, inside the window. ends_at is exclusive.
  def dates(event)
    first = [ event.starts_at.to_date, @from.to_date ].max
    last = [ (event.ends_at - 1.second).to_date, @to.to_date - 1 ].min
    (first..last).to_a
  end

  def window_dates
    @from.to_date...@to.to_date
  end
end
