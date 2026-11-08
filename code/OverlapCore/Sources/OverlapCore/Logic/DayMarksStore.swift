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
