# builds a demo day on the board, with times relative to NOW
# to run:  bin/rails demo:day                         (scenario "normaal")
#          SCENARIO=thuisdag bin/rails demo:day
#          SCENARIO=feestdag bin/rails demo:day
#          SCENARIO=kerstvakantie bin/rails demo:day
#          SCENARIO=vandaag bin/rails demo:day
#          SCENARIO=regels bin/rails demo:day
#          SCENARIO=verjaardag DATE=2027-04-24 bin/rails demo:day   (then open /?dag=2027-04-24)
# only works in development
#
# everyone NOT listed in a scenario has no event and shows in "Wie werkt vandaag".
# DATE=yyyy-mm-dd fills another day instead of today. Times are then relative
# to 09:00, the moment the board shows for another day.
# times are [status, from, to] in hours relative to the current hour;
# nil, nil = all day. Someone with two events at once gets a list of them.
# A name in on_duty that matches nobody shows as "Onbekend" (like a typo).
# stoelmassage: true = Viv gives chair massages today (block in the header).
#
# The "regels" scenario uses calendar titles instead: each [calendar, title, from, to]
# goes through CalendarRules, like the Google sync will, and the task prints what
# each title turned into.

namespace :demo do
  desc "Rebuild a day's board with a demo scenario (SCENARIO=normaal|thuisdag|feestdag|kerstvakantie|vandaag|regels|verjaardag, DATE=yyyy-mm-dd)"
  task day: :environment do
    abort "Only for development!" unless Rails.env.development?

    scenarios = {
      # mixed day: a bit of everything. Esther is at the dentist right now
      # (a timed afwezig event), so she shows "terug om ..." in Afwezig.
      "normaal" => {
        events: {
          "James"   => [ "thuis",     nil, nil ],
          "Sam"     => [ "thuis",     nil, nil ],
          "Joost"   => [ "vakantie",  nil, nil ],
          "Wouter"  => [ "afwezig",   nil, nil ],
          "Esther"  => [ "afwezig",   0,   2 ]
        },
        on_duty: %w[Nesli Tobias],
        stoelmassage: true
      },

      # most people at home: "Wie werkt vandaag" is full, home workers come last,
      # "Afwezig" is empty, and both people on duty are home -> "Niemand beschikbaar"
      "thuisdag" => {
        events: {
          "Arthur" => [ "thuis", nil, nil ],
          "Barry"  => [ "thuis", nil, nil ],
          "Esther" => [ "thuis", nil, nil ],
          "James"  => [ "thuis", nil, nil ],
          "Joost"  => [ "thuis", nil, nil ],
          "Sam"    => [ "thuis", nil, nil ],
          "Tobias" => [ "thuis", nil, nil ],
          "Wouter" => [ "thuis", nil, nil ]
        },
        on_duty: %w[Tobias Sam]
      },

      # public holiday: everyone is away. "Wie werkt vandaag" is empty
      # ("Vandaag werkt niemand."), "Afwezig" has the longest possible list,
      # and nobody on duty is available
      "feestdag" => {
        events: %w[Arthur Barry Esther James Joost Maarten Nesli Sam Tobias Willem-Jan Wouter]
                  .to_h { |name| [ name, [ "vakantie", nil, nil ] ] },
        on_duty: %w[Nesli Tobias]
      },

      # holiday season: "Afwezig" gets long, the office is almost empty,
      # and a typo in the Ticketdienst calendar ("Tobia") shows the "Onbekend" warning
      "kerstvakantie" => {
        events: {
          "Arthur"     => [ "vakantie", nil, nil ],
          "Barry"      => [ "vakantie", nil, nil ],
          "Esther"     => [ "vakantie", nil, nil ],
          "Joost"      => [ "vakantie", nil, nil ],
          "Willem-Jan" => [ "vakantie", nil, nil ],
          "Maarten"    => [ "afwezig",  nil, nil ],
          "James"      => [ "thuis",    nil, nil ]
        },
        on_duty: %w[Nesli Tobia]
      },

      # today's real roster (21-12-2026): Joost, Wouter and Barry are away,
      # the other 8 work. Wouter is on Ticketdienst but away, so only James is available.
      # No stoelmassage.
      "vandaag" => {
        events: {
          "Joost"  => [ "afwezig", nil, nil ],
          "Wouter" => [ "afwezig", nil, nil ],
          "Barry"  => [ "afwezig", nil, nil ]
        },
        on_duty: %w[James Wouter]
      },

      # the calendar rules (CalendarRules), with titles as they appear in Google.
      # Check the printed list against the board.
      "regels" => {
        titles: [
          [ :niet_op_kantoor, "Nesli werkt thuis" ],            # Wie werkt vandaag + house
          [ :niet_op_kantoor, "Tobias 7-15" ],                  # working hours: Wie werkt vandaag
          [ :niet_op_kantoor, "Esther tandarts",  0,  2 ],      # now: Afwezig, terug om ...
          [ :niet_op_kantoor, "Sam huisarts",    -3, -1 ],      # over: back in Wie werkt vandaag
          [ :niet_op_kantoor, "James fysio",      2,  3 ],      # later today: still working
          [ :niet_op_kantoor, "Barry vrij" ],                   # Afwezig
          [ :niet_op_kantoor, "joost Ziek" ],                   # Afwezig (any case)
          [ :niet_op_kantoor, "Pieter vrij" ],                  # unknown name: only printed
          [ :vakanties,       "Wouter vakantie Thailand" ],     # Afwezig, "Vakantie"
          [ :vakanties,       "Arthur overleg",   0,  1 ],      # timed in Vakanties: ignored
          [ :vakanties,       "Viv Stoelmassage", -1, 2 ],      # stoelmassage block
          [ :ticketdienst,    "Willem-Jan + Maarten + Nesli" ]  # Stalwacht: first two only
        ]
      },

      # birthdays (best with DATE=2027-04-24: Nesli and Tobias's birthday).
      # Nesli works from home (house + cake), Tobias is on holiday ("Vakantie" + cake),
      # James is at the dentist (terug om ... , no cake).
      "verjaardag" => {
        events: {
          "Nesli"  => [ "thuis",    nil, nil ],
          "Tobias" => [ "vakantie", nil, nil ],
          "James"  => [ "afwezig",  0,   2 ]
        },
        on_duty: %w[Sam Esther]
      }
    }

    name = ENV.fetch("SCENARIO", "normaal")
    scenario = scenarios.fetch(name) do
      abort "Unknown scenario '#{name}'. Choose from: #{scenarios.keys.join(', ')}"
    end

    today = ENV["DATE"].present? ? Date.iso8601(ENV["DATE"]) : Time.zone.today
    hour  = if today == Time.zone.today
      Time.current.beginning_of_hour
    else
      today.in_time_zone.change(hour: BoardController::START_OF_DAY)
    end

    ActiveRecord::Base.transaction do
      # start with a clean day
      CalEvent.where(starts_at: today.all_day).destroy_all
      Ticketdienst.where(date: today).delete_all
      Stoelmassage.where(date: today).delete_all

      scenario.fetch(:titles, []).each_with_index do |(calendar, title, from, to), i|
        all_day   = from.nil?
        starts_at = all_day ? today.beginning_of_day : hour + from.hours
        ends_at   = all_day ? today.end_of_day       : hour + to.hours
        event_id  = "demo-regels-#{today}-#{i}"
        find = ->(name) { Employee.find_by("lower(name) = ?", name.downcase) }

        outcome =
          case calendar
          when :ticketdienst
            names = CalendarRules.ticketdienst(title)
            names.each do |name|
              Ticketdienst.create!(date: today, raw_name: name, employee: find.(name), google_event_id: event_id)
            end
            "Stalwacht: #{names.join(', ')}"
          when :vakanties
            if CalendarRules.stoelmassage?(title)
              Stoelmassage.create!(date: today, google_event_id: event_id)
              "stoelmassage block"
            end
          end

        result =
          case calendar
          when :niet_op_kantoor then CalendarRules.niet_op_kantoor(title)
          when :vakanties       then CalendarRules.vakanties(title, all_day:) unless outcome
          end

        if result
          employee = find.(result.name)
          outcome =
            if employee.nil? then "unknown name '#{result.name}', skipped (the sync will log this)"
            elsif result.working? then "works, nothing stored"
            else
              CalEvent.create!(employee:, google_event_id: event_id, status: result.status,
                               all_day:, starts_at:, ends_at:)
              "#{result.status}#{" #{starts_at.strftime('%H:%M')}-#{ends_at.strftime('%H:%M')}" unless all_day}"
            end
        end

        puts format("  %-16s %-30s -> %s", calendar, title.inspect, outcome || "ignored")
      end

      scenario.fetch(:events, {}).each do |employee_name, event_or_events|
        employee = Employee.find_by!(name: employee_name)
        # one event [status, from, to], or a list of them
        events = event_or_events.first.is_a?(Array) ? event_or_events : [ event_or_events ]

        events.each_with_index do |(status, from, to), i|
          all_day = from.nil?
          CalEvent.create!(
            employee: employee,
            google_event_id: "demo-#{employee_name.downcase}-#{today}-#{i}",
            status: status,
            all_day: all_day,
            starts_at: all_day ? today.beginning_of_day : hour + from.hours,
            ends_at:   all_day ? today.end_of_day       : hour + to.hours
          )
        end
      end

      scenario.fetch(:on_duty, []).each do |employee_name|
        Ticketdienst.create!(
          date: today,
          raw_name: employee_name,
          employee: Employee.find_by(name: employee_name), # nil = unknown name
          google_event_id: "demo-ticketdienst-#{today}"
        )
      end

      if scenario[:stoelmassage]
        Stoelmassage.create!(date: today, google_event_id: "demo-viv-#{today}")
      end
    end

    puts "Demo day ready: #{name} on #{today}#{" (open /?dag=#{today})" unless today == Time.zone.today}"
  end
end
