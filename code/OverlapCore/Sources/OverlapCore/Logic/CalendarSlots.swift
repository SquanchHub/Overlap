import Foundation

/// Rules for the time slots a user marks on a day. Slots are minutes after local midnight.
public enum CalendarSlots {
  /// Hourly slots starting 9:00 AM through 8:00 PM, so the last one ends at 9:00 PM.
  public static let hourlyNineToNine: [Int] = Array(stride(from: 540, through: 1200, by: 60))

  /// True once the slot has started. A slot with no instant on that day counts as past.
  public static func isPast(day: CalendarDate, minuteOfDay: Int, now: Date, in timeZone: TimeZone)
    -> Bool
  {
    guard let start = day.instant(minuteOfDay: minuteOfDay, in: timeZone) else { return true }
    return start < now
  }

  /// The slots in `minutes` that have not started yet.
  public static func openMinutes(
    day: CalendarDate, minutes: [Int], now: Date, in timeZone: TimeZone
  ) -> [Int] {
    minutes.filter { !isPast(day: day, minuteOfDay: $0, now: now, in: timeZone) }
  }

  public enum BulkAction: Equatable, Sendable {
    case selectAll, clear, unavailable
  }

  /// Clear when every open slot is marked, select all otherwise, unavailable with none open.
  public static func bulkAction(marked: Set<Int>, open: [Int]) -> BulkAction {
    if open.isEmpty { return .unavailable }
    return marked.isSuperset(of: open) ? .clear : .selectAll
  }

  /// Applies `action` to the open slots only, so marks on past slots are kept.
  public static func applying(_ action: BulkAction, to marked: Set<Int>, open: [Int]) -> Set<Int> {
    switch action {
    case .selectAll: marked.union(open)
    case .clear: marked.subtracting(open)
    case .unavailable: marked
    }
  }
}
