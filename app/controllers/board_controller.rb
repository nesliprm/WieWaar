class BoardController < ApplicationController
  def show
    @now = Time.current
    @events = Employee.active.order(:name).to_h { |e| [ e, e.current_events_at(@now) ] }
    @statuses = @events.transform_values { |events| Employee.statuses_for(events) }
    @ticketdienst = Ticketdienst.on(Time.zone.today).includes(:employee).order(:raw_name)
    @stoelmassage = Stoelmassage.on(Time.zone.today).exists?
  end
end
