require "test_helper"

class CalendarRulesTest < ActiveSupport::TestCase
  def niet_op_kantoor(title) = CalendarRules.niet_op_kantoor(title)

  test "vrij and ziek mean afwezig" do
    assert_equal CalendarRules::Result.new(name: "Nesli", status: "afwezig"), niet_op_kantoor("Nesli vrij")
    assert_equal "afwezig", niet_op_kantoor("Nesli ziek").status
  end

  test "an appointment means afwezig" do
    assert_equal "afwezig", niet_op_kantoor("Nesli tandarts").status
  end

  test "unknown words mean afwezig" do
    assert_equal "afwezig", niet_op_kantoor("Nesli prive").status
    assert_equal "afwezig", niet_op_kantoor("Nesli").status
  end

  test "thuis anywhere after the name means working from home" do
    assert_equal "thuis", niet_op_kantoor("Nesli werkt thuis").status
    assert_equal "thuis", niet_op_kantoor("joost Thuiswerken").status
    assert_equal "joost", niet_op_kantoor("joost Thuiswerken").name
  end

  test "working hours mean working, nothing stored" do
    assert niet_op_kantoor("Tobias 7-15").working?
    assert niet_op_kantoor("Tobias 8:30 - 17").working?
    assert niet_op_kantoor("Tobias 9.00-13.00").working?
  end

  test "a hyphenated name stays whole" do
    assert_equal "Willem-Jan", niet_op_kantoor("  Willem-Jan  vrij ").name
  end

  test "an empty title is ignored" do
    assert_nil niet_op_kantoor("")
    assert_nil niet_op_kantoor(nil)
  end

  test "an all-day holiday means vakantie" do
    assert_equal CalendarRules::Result.new(name: "Nesli", status: "vakantie"),
                 CalendarRules.vakanties("Nesli vakantie Thailand", all_day: true)
  end

  test "timed events in Vakanties are ignored" do
    assert_nil CalendarRules.vakanties("Sam overleg", all_day: false)
  end

  test "Viv stoelmassage is not a holiday, in any case" do
    assert CalendarRules.stoelmassage?("Viv Stoelmassage")
    assert CalendarRules.stoelmassage?(" viv  stoelmassage ")
    assert_nil CalendarRules.vakanties("Viv Stoelmassage", all_day: false)
    assert_not CalendarRules.stoelmassage?("Viv vakantie")
  end

  test "ticketdienst splits on + and keeps the first two names" do
    assert_equal %w[Nesli Tobias], CalendarRules.ticketdienst("Nesli + Tobias")
    assert_equal %w[Willem-Jan Sam], CalendarRules.ticketdienst("Willem-Jan+Sam + James + Joost")
    assert_equal [], CalendarRules.ticketdienst("")
  end
end
