# The Google Calendar sync by hand (in production it runs every 5 minutes).
#
#   bin/rails calendar:add KIND=niet_op_kantoor ID=abc123@group.calendar.google.com
#   bin/rails calendar:list
#   bin/rails calendar:sync
#
# KIND is niet_op_kantoor, vakanties or ticketdienst. The ID is in Google Calendar:
# the calendar's settings -> "Integrate calendar" -> Calendar ID.
namespace :calendar do
  desc "Add or change a shared calendar (KIND=... ID=...)"
  task add: :environment do
    kind = ENV.fetch("KIND") { abort "Give KIND=#{CalendarSync.kinds.keys.join('|')}" }
    id   = ENV.fetch("ID")   { abort "Give ID=<Google calendar ID>" }

    calendar = CalendarSync.find_or_initialize_by(kind:)
    calendar.update!(google_calendar_id: id, sync_token: nil)
    puts "#{kind}: #{id}"
  end

  desc "List the shared calendars and when they were last synced"
  task list: :environment do
    CalendarSync.order(:kind).each do |calendar|
      synced = calendar.last_synced_at&.strftime("%d-%m %H:%M") || "never"
      puts format("%-16s %-60s last synced: %s", calendar.kind, calendar.google_calendar_id, synced)
    end
    puts "No calendars yet. Add one with: bin/rails calendar:add KIND=... ID=..." if CalendarSync.none?
  end

  desc "Read all shared calendars now"
  task sync: :environment do
    results = CalendarImport.run_all
    results.each do |result|
      puts "#{result.calendar_sync.kind}: #{result.stored} stored"
      result.unknown.each { |title| puts "  unknown name: #{title.inspect}" }
    end
    failed = CalendarSync.count - results.size
    abort "#{failed} calendar(s) failed, see log/#{Rails.env}.log" if failed.positive?
  end
end
