module ApplicationHelper
  # "Laatst bijgewerkt om 15:52", based on the calendar that synced longest ago,
  # so the text never looks fresher than the oldest data. Adds the date when it
  # is not from today. Nil when no calendar has synced yet.
  def last_synced_text(calendars = CalendarSync.all)
    times = calendars.map(&:last_synced_at)
    return if times.empty? || times.any?(&:nil?)

    oldest = times.min
    return "Laatst bijgewerkt om #{l(oldest, format: '%H:%M')}" if oldest.to_date == Time.zone.today

    "Laatst bijgewerkt op #{l(oldest, format: '%-d %B')} om #{l(oldest, format: '%H:%M')}"
  end
end
