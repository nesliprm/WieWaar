# Birthdays live only in the database, never in the code: the repo is public.
#
#   bin/rails employees:birthday NAME=Nesli DATE=24-04     (day-month)
#   bin/rails employees:birthday NAME=Nesli DATE=          (remove)
#   bin/rails employees:birthdays
namespace :employees do
  desc "Set someone's birthday (NAME=... DATE=day-month)"
  task birthday: :environment do
    name = ENV.fetch("NAME") { abort "Give NAME=<first name>" }
    employee = Employee.find_by("lower(name) = ?", name.downcase) || abort("Nobody called #{name}")

    date = ENV.fetch("DATE") { abort "Give DATE=day-month, e.g. DATE=24-04" }
    day, month = date.split("-").map { |part| Integer(part, 10) } if date.present?
    employee.update(birth_day: day, birth_month: month) ||
      abort("#{employee.name}: #{employee.errors.full_messages.to_sentence}")

    puts date.present? ? "#{employee.name}: #{day}-#{month}" : "#{employee.name}: no birthday"
  rescue ArgumentError
    abort "Use DATE=day-month, e.g. DATE=24-04"
  end

  desc "List the birthdays"
  task birthdays: :environment do
    Employee.active.order(:birth_month, :birth_day, :name).each do |employee|
      date = employee.birth_month ? I18n.l(Date.new(2000, employee.birth_month, employee.birth_day), format: "%-d %B") : "-"
      puts format("%-12s %s", employee.name, date)
    end
  end
end
