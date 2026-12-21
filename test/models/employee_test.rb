require "test_helper"

class EmployeeTest < ActiveSupport::TestCase
  def events(*statuses)
    statuses.map { |status| CalEvent.new(status: status) }
  end

  test "no events means at the office" do
    assert_equal [ "kantoor" ], Employee.statuses_for([])
  end

  test "a werkt thuis event means working from home" do
    assert_equal [ "thuis" ], Employee.statuses_for(events("thuis"))
  end

  test "afwezig wins over thuis" do
    assert_equal [ "afwezig" ], Employee.statuses_for(events("thuis", "afwezig"))
  end

  test "vakantie wins over afwezig, so the tag shows" do
    assert_equal [ "vakantie" ], Employee.statuses_for(events("afwezig", "vakantie"))
  end

  def person(day, month) = Employee.new(name: "Nesli", email: "n@example.com", birth_day: day, birth_month: month)

  test "birthday on the day itself, every year" do
    nesli = person(24, 4)
    assert nesli.birthday_on?(Date.new(2027, 4, 24))
    assert nesli.birthday_on?(Date.new(2030, 4, 24))
    assert_not nesli.birthday_on?(Date.new(2027, 4, 25))
  end

  test "no birthday set means never" do
    assert_not person(nil, nil).birthday_on?(Date.new(2027, 4, 24))
  end

  test "a 29 February birthday shows on 28 February in other years" do
    leap = person(29, 2)
    assert leap.birthday_on?(Date.new(2028, 2, 29))
    assert_not leap.birthday_on?(Date.new(2028, 2, 28))
    assert leap.birthday_on?(Date.new(2027, 2, 28))
  end

  test "a birthday must be a real day, with both day and month" do
    assert person(29, 2).valid?
    assert_not person(31, 2).valid?
    assert_not person(24, nil).valid?
    assert_not person(1, 13).valid?
  end
end
