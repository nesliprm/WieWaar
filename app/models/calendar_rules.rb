# The rules that turn an event title from a shared calendar into what the
# board shows. The Google sync calls these; they know nothing about Google.
#
# Niet op kantoor (checked in this order):
#   "Nesli werkt thuis"   -> thuis   (Wie werkt vandaag, house icon)
#   "Tobias 7-15"         -> works   (working hours: Wie werkt vandaag, nothing stored)
#   "Nesli tandarts"      -> afwezig (a timed event only counts while it runs: "terug om ...")
#   "Nesli vrij" / "ziek" -> afwezig (all day; unknown words too)
# Vakanties:
#   "Viv stoelmassage"    -> stoelmassage block
#   "Nesli vakantie Rome" -> vakantie (all-day only; timed events are ignored)
# Ticketdienst:
#   "Nesli + Tobias"      -> the first two names
module CalendarRules
  # name: the first word of the title, to match an employee's first name.
  # status: "thuis", "afwezig" or "vakantie"; nil means working, store nothing.
  Result = Data.define(:name, :status) do
    def working? = status.nil?
  end

  WORKING_HOURS = /\A\d{1,2}([:.]\d{2})?\s*-\s*\d{1,2}([:.]\d{2})?\z/
  STOELMASSAGE  = "viv stoelmassage"

  module_function

  def niet_op_kantoor(title)
    name, rest = split(title)
    return if name.nil?

    status =
      if rest.match?(/thuis/i) then "thuis"
      elsif rest.match?(WORKING_HOURS) then nil
      else "afwezig"
      end
    Result.new(name:, status:)
  end

  def vakanties(title, all_day:)
    return if stoelmassage?(title) || !all_day

    name, _rest = split(title)
    Result.new(name:, status: "vakantie") if name
  end

  def stoelmassage?(title)
    title.to_s.squish.casecmp?(STOELMASSAGE)
  end

  # Split on "+" only, so "Willem-Jan" stays whole.
  def ticketdienst(title)
    title.to_s.split("+").map(&:squish).compact_blank.first(2)
  end

  # "Nesli werkt thuis" -> ["Nesli", "werkt thuis"]
  def split(title)
    name, rest = title.to_s.squish.split(" ", 2)
    [ name, rest.to_s ]
  end
end
