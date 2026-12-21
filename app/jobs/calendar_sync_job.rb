# Reads all shared calendars. Runs every few minutes (config/recurring.yml).
class CalendarSyncJob < ApplicationJob
  queue_as :default

  def perform
    CalendarImport.run_all
  end
end
