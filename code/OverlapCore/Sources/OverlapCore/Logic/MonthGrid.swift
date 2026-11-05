/// Lays a month out as weeks for a calendar grid.
public enum MonthGrid {
  /// Rows of exactly seven cells, starting on `firstWeekday` (1 is Sunday through 7 is
  /// Saturday). Cells before the 1st and after the last day are nil.
  public static func weeks(of month: CalendarMonth, firstWeekday: Int) -> [[CalendarDate?]] {
    precondition((1...7).contains(firstWeekday), "firstWeekday must be 1...7")
    let days = month.days
    let leading = ((days[0].weekday - firstWeekday) % 7 + 7) % 7
    var cells: [CalendarDate?] = Array(repeating: nil, count: leading) + days
    cells += Array(repeating: nil, count: (7 - cells.count % 7) % 7)
    return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
  }

  /// The weekday numbers in column order, starting from `firstWeekday`.
  public static func weekdayOrder(firstWeekday: Int) -> [Int] {
    precondition((1...7).contains(firstWeekday), "firstWeekday must be 1...7")
    return (0..<7).map { (firstWeekday - 1 + $0) % 7 + 1 }
  }
}
