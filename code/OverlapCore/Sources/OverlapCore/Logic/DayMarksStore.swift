/// Where the calendar screen reads and writes the slots a user has marked free.
///
/// Synchronous on purpose: the screen keeps marks in memory, and T-16 supplies the
/// persistent store behind this protocol. See design.md §5.4.
@MainActor
public protocol DayMarksStore: AnyObject {
  /// Marked minutes after local midnight on `day`.
  func marks(on day: CalendarDate) -> Set<Int>
  /// Replaces every mark on `day`; an empty set removes the day.
  func setMarks(_ minutes: Set<Int>, on day: CalendarDate)
  /// Days in `month` with at least one mark, and how many.
  func markedDays(in month: CalendarMonth) -> [CalendarDate: Int]
}

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-calendar-backend-integration.md.
extension DayMarksStore {
  public func calendarDay(on date: CalendarDate) -> CalendarDay {
    CalendarDay(date: date, availableMinutes: marks(on: date))
  }

  public func setDay(_ day: CalendarDay) {
    setMarks(day.availableMinutes, on: day.date)
  }
}
