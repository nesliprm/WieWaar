module BoardHelper
  ZONES = [
    { key: "werkt",   icon: "office", title: "Wie werkt vandaag", statuses: %w[kantoor thuis],
      empty: "Vandaag werkt niemand." },
    { key: "afwezig", icon: "away",   title: "Afwezig",           statuses: %w[bij_klant prive vakantie ziek afwezig],
      empty: "Vandaag is niemand afwezig." }
  ].freeze

  NOT_AVAILABLE_FOR_DUTY = %w[thuis vakantie ziek afwezig].freeze

  def available_for_duty?(ticketdienst, statuses)
    ticketdienst.employee.present? &&
      (statuses.fetch(ticketdienst.employee, []) & NOT_AVAILABLE_FOR_DUTY).empty?
  end

  # People whose status matches one of the zone's statuses.
  # People who work from home come last; both groups stay in alphabetical order.
  def people_in(zone, statuses)
    people = statuses.select { |_employee, list| (list & zone[:statuses]).any? }
    at_office, at_home = people.partition { |_employee, list| !working_from_home?(list) }
    at_office + at_home
  end

  # The event that explains why someone is in this zone (for "tot 17:00" etc.).
  def zone_event(zone, events)
    events.find { |event| zone[:statuses].include?(event.status) }
  end

  # Short label shown next to the name.
  def status_tag(statuses)
    "Vakantie" if statuses.include?("vakantie")
  end

  # True when someone works from home today (house icon next to the name).
  def working_from_home?(statuses)
    statuses.include?("thuis")
  end

  def status_detail(event)
    return if event.nil? || event.all_day?

    time = localize(event.ends_at, format: "%H:%M")
    case event.status
    when "prive", "bij_klant" then "terug om #{time}"
    end
  end
end
