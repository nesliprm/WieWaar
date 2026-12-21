module BoardHelper
  ZONES = [
    { key: "werkt",   icon: "office", title: "Wie werkt vandaag", statuses: %w[kantoor thuis],
      empty: "Vandaag werkt niemand." },
    { key: "afwezig", icon: "away",   title: "Afwezig",           statuses: %w[vakantie afwezig],
      empty: "Vandaag is niemand afwezig." }
  ].freeze

  NOT_AVAILABLE_FOR_DUTY = %w[thuis vakantie afwezig].freeze

  # "vandaag", "morgen" or "op woensdag 24 december", for the zone titles.
  def day_word(date)
    return "vandaag" if date == Time.zone.today
    return "morgen" if date == Time.zone.tomorrow

    "op #{l(date, format: '%A %-d %B')}"
  end

  # Zone texts say "vandaag"; on another day they name that day.
  def for_day(text, date)
    word = day_word(date)
    text.sub("vandaag", word).sub("Vandaag", word.upcase_first)
  end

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

  # Short label shown next to the name: "Vakantie", or "terug om 11:30" during
  # a timed appointment (an all-day afwezig event means no return time today).
  def status_tag(statuses, events = [])
    return "Vakantie" if statuses.include?("vakantie")
    return unless statuses.include?("afwezig")

    away = events.select(&:afwezig?)
    return if away.empty? || away.any?(&:all_day?)

    "terug om #{l(away.map(&:ends_at).max, format: '%H:%M')}"
  end

  # True when someone works from home today (house icon next to the name).
  def working_from_home?(statuses)
    statuses.include?("thuis")
  end
end
