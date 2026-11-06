import Observation
import OverlapCore

/// Keeps marks in memory only. They are lost when the app quits; T-16 replaces this store.
@MainActor
@Observable
final class InMemoryDayMarksStore: DayMarksStore {
  private var storage: [CalendarDate: Set<Int>] = [:]

  init() {}

  func marks(on day: CalendarDate) -> Set<Int> {
    storage[day] ?? []
  }

  func setMarks(_ minutes: Set<Int>, on day: CalendarDate) {
    storage[day] = minutes.isEmpty ? nil : minutes
  }

  func markedDays(in month: CalendarMonth) -> [CalendarDate: Int] {
    storage.filter { CalendarMonth(containing: $0.key) == month }.mapValues(\.count)
  }
}
