class BoardController < ApplicationController
  # Another day than today is shown as it will be at the start of the working day.
  START_OF_DAY = 9

  # /                     today, live
  # /?dag=morgen          tomorrow
  # /?dag=2026-12-24      any day (the sync reads today and the next 7 days)
  def show
    @date = board_date
    @now = @date == Time.zone.today ? Time.current : @date.in_time_zone.change(hour: START_OF_DAY)
    @events = Employee.active.order(:name).to_h { |e| [ e, e.current_events_at(@now) ] }
    @statuses = @events.transform_values { |events| Employee.statuses_for(events) }
    @ticketdienst = Ticketdienst.on(@date).includes(:employee).order(:raw_name)
    @stoelmassage = Stoelmassage.on(@date).exists?
  end

  private

  def board_date
    case params[:dag]
    when "morgen" then Time.zone.tomorrow
    when /\A\d{4}-\d{2}-\d{2}\z/ then Date.iso8601(params[:dag])
    else Time.zone.today
    end
  rescue Date::Error
    Time.zone.today
  end
end
