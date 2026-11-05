import Testing

@testable import OverlapCore

struct CalendarMonthTests {
  private func month(_ year: Int, _ month: Int) throws -> CalendarMonth {
    try #require(CalendarMonth(year: year, month: month))
  }

  private func date(_ year: Int, _ month: Int, _ day: Int) throws -> CalendarDate {
    try #require(CalendarDate(year: year, month: month, day: day))
  }

  @Test(arguments: [(2026, 0), (2026, 13), (1899, 12), (2101, 1)])
  func rejectsInvalidMonths(year: Int, month: Int) {
    #expect(CalendarMonth(year: year, month: month) == nil)
  }

  @Test(arguments: [(2028, 29), (2000, 29), (1900, 28), (2100, 28), (2026, 28)])
  func februaryLength(year: Int, days: Int) throws {
    #expect(try month(year, 2).days.count == days)
  }

  @Test func daysListEveryDayInOrder() throws {
    let days = try month(2026, 11).days
    #expect(days.count == 30)
    #expect(try days.first == date(2026, 11, 1))
    #expect(try days.last == date(2026, 11, 30))
    #expect(zip(days, days.dropFirst()).allSatisfy { $0.adding(days: 1) == $1 })
  }

  @Test func containingDate() throws {
    #expect(try CalendarMonth(containing: date(2028, 2, 29)) == month(2028, 2))
  }

  @Test func nextAndPreviousRollOverTheYear() throws {
    #expect(try month(2026, 12).next == month(2027, 1))
    #expect(try month(2027, 1).previous == month(2026, 12))
    #expect(try month(2026, 11).next == month(2026, 12))
    #expect(try month(2026, 11).previous == month(2026, 10))
  }

  @Test func navigationStopsAtTheSupportedRange() throws {
    #expect(try month(2100, 12).next == month(2100, 12))
    #expect(try month(1900, 1).previous == month(1900, 1))
  }

  @Test func ordersChronologically() throws {
    #expect(try month(2026, 12) < month(2027, 1))
    #expect(try month(2026, 2) < month(2026, 11))
  }

  @Test func defaultSelectionIsTodayInsideTheMonth() throws {
    let today = try date(2026, 11, 4)
    #expect(try month(2026, 11).defaultSelection(today: today) == today)
  }

  @Test func defaultSelectionIsTheFirstOutsideTheMonth() throws {
    let today = try date(2026, 11, 4)
    #expect(try month(2026, 12).defaultSelection(today: today) == date(2026, 12, 1))
    #expect(try month(2026, 10).defaultSelection(today: today) == date(2026, 10, 1))
  }
}
