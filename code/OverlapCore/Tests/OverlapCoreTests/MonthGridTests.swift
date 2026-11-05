import Testing

@testable import OverlapCore

struct MonthGridTests {
  private func month(_ year: Int, _ month: Int) throws -> CalendarMonth {
    try #require(CalendarMonth(year: year, month: month))
  }

  private func leadingBlanks(_ weeks: [[CalendarDate?]]) -> Int {
    weeks.first?.prefix { $0 == nil }.count ?? 0
  }

  @Test(arguments: [
    // (year, month, firstWeekday, leading blanks, rows)
    (2026, 11, 1, 0, 5),
    (2026, 11, 2, 6, 6),
    (2026, 11, 7, 1, 5),
    (2026, 2, 1, 0, 4),
    (2027, 2, 2, 0, 4),
    (2026, 8, 1, 6, 6),
  ])
  func shapeMatchesRealCalendars(
    year: Int, monthNumber: Int, firstWeekday: Int, blanks: Int, rows: Int
  ) throws {
    let weeks = MonthGrid.weeks(of: try month(year, monthNumber), firstWeekday: firstWeekday)
    #expect(leadingBlanks(weeks) == blanks)
    #expect(weeks.count == rows)
  }

  @Test func februaryOf2028StartsOnTuesday() throws {
    let weeks = MonthGrid.weeks(of: try month(2028, 2), firstWeekday: 1)
    #expect(leadingBlanks(weeks) == 2)
    #expect(weeks.joined().compactMap { $0 }.count == 29)
  }

  @Test(arguments: [
    (1, [1, 2, 3, 4, 5, 6, 7]),
    (2, [2, 3, 4, 5, 6, 7, 1]),
    (7, [7, 1, 2, 3, 4, 5, 6]),
  ])
  func weekdayOrderRotates(firstWeekday: Int, expected: [Int]) {
    #expect(MonthGrid.weekdayOrder(firstWeekday: firstWeekday) == expected)
  }

  @Test(arguments: 1...7)
  func everyGridIsWellFormed(firstWeekday: Int) throws {
    let order = MonthGrid.weekdayOrder(firstWeekday: firstWeekday)
    #expect(Set(order) == Set(1...7))
    for year in 2020...2030 {
      for monthNumber in 1...12 {
        let current = try month(year, monthNumber)
        let weeks = MonthGrid.weeks(of: current, firstWeekday: firstWeekday)
        #expect(weeks.allSatisfy { $0.count == 7 })
        let cells = Array(weeks.joined())
        // Blanks only at the ends, and the days in between are exactly the month.
        let firstDay = try #require(cells.firstIndex { $0 != nil })
        let lastDay = try #require(cells.lastIndex { $0 != nil })
        #expect(cells[firstDay...lastDay].allSatisfy { $0 != nil })
        #expect(cells.compactMap { $0 } == current.days)
        #expect(firstDay < 7)
        #expect(cells.count - lastDay - 1 < 7)
        // Each day sits in the column for its weekday.
        for (index, cell) in cells.enumerated() {
          if let cell { #expect(order[index % 7] == cell.weekday) }
        }
      }
    }
  }
}
