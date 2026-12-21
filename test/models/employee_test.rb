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
end
