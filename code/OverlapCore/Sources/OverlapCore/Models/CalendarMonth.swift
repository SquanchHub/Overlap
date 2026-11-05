/// A month on the wall calendar, inside `CalendarDate.supportedYears`.
public struct CalendarMonth: Hashable, Comparable, Sendable {
  public let year: Int
  public let month: Int

  public init?(year: Int, month: Int) {
    guard CalendarDate.supportedYears.contains(year), (1...12).contains(month) else { return nil }
    self.year = year
    self.month = month
  }

  public init(containing date: CalendarDate) {
    year = date.year
    month = date.month
  }

  /// The following month, or this month at the end of the supported range.
  public var next: CalendarMonth {
    let following =
      month == 12
      ? CalendarMonth(year: year + 1, month: 1) : CalendarMonth(year: year, month: month + 1)
    return following ?? self
  }

  /// The preceding month, or this month at the start of the supported range.
  public var previous: CalendarMonth {
    let preceding =
      month == 1
      ? CalendarMonth(year: year - 1, month: 12) : CalendarMonth(year: year, month: month - 1)
    return preceding ?? self
  }

  /// Every day of the month, in order.
  public var days: [CalendarDate] {
    (1...CalendarDate.daysIn(month: month, year: year)).compactMap {
      CalendarDate(year: year, month: month, day: $0)
    }
  }

  /// `today` when it falls in this month, otherwise the 1st.
  public func defaultSelection(today: CalendarDate) -> CalendarDate {
    if CalendarMonth(containing: today) == self { return today }
    guard let first = CalendarDate(year: year, month: month, day: 1) else {
      preconditionFailure("Every supported month has a 1st")
    }
    return first
  }

  public static func < (lhs: CalendarMonth, rhs: CalendarMonth) -> Bool {
    (lhs.year, lhs.month) < (rhs.year, rhs.month)
  }
}
