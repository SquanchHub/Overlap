import Foundation
import Observation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-calendar-refresh.md.
@MainActor struct CalendarRefreshTests {
  private let zone = TimeZone(identifier: "America/Chicago")!
  private let now = ISO8601DateFormatter().date(from: "2026-11-09T14:00:00Z")!

  @Test func rowsAndBadgesChangeInTheSameTap() {
    let model = CalendarViewModel(store: PlainMarksStore(), now: now, timeZone: zone)
    #expect(model.rows.first?.state == .notFree)
    model.toggle(minuteOfDay: 540)
    #expect(model.rows.first?.state == .free)
    #expect(model.badge(for: model.selectedDay) == .marked(count: 1))
    model.toggle(minuteOfDay: 540)
    #expect(model.rows.first?.state == .notFree)
    #expect(model.badge(for: model.selectedDay) == .none)
  }

  @Test func bulkSelectionAndClearRefreshWithoutReloadingTheScreen() {
    let model = CalendarViewModel(store: PlainMarksStore(), now: now, timeZone: zone)
    model.performBulkAction()
    #expect(model.rows.allSatisfy { $0.state == .free })
    #expect(model.bulkAction == .clear)
    #expect(model.badge(for: model.selectedDay) == .marked(count: 12))
    model.performBulkAction()
    #expect(model.rows.allSatisfy { $0.state == .notFree })
    #expect(model.bulkAction == .selectAll)
    #expect(model.badge(for: model.selectedDay) == .none)
  }

  @Test func observationInvalidatesEvenWithANonObservableStore() {
    let model = CalendarViewModel(store: PlainMarksStore(), now: now, timeZone: zone)
    let flag = RefreshFlag()
    withObservationTracking {
      _ = model.rows
      _ = model.badge(for: model.selectedDay)
    } onChange: {
      flag.mark()
    }
    model.toggle(minuteOfDay: 540)
    #expect(flag.wasMarked)
    #expect(model.rows.first?.state == .free)
  }
}

@MainActor private final class PlainMarksStore: DayMarksStore {
  private var days: [CalendarDate: Set<Int>] = [:]
  func marks(on day: CalendarDate) -> Set<Int> { days[day] ?? [] }
  func setMarks(_ minutes: Set<Int>, on day: CalendarDate) { days[day] = minutes }
  func markedDays(in month: CalendarMonth) -> [CalendarDate: Int] {
    days.filter { CalendarMonth(containing: $0.key) == month }.mapValues(\.count)
  }
}

private final class RefreshFlag: @unchecked Sendable {
  private let lock = NSLock()
  private var marked = false
  var wasMarked: Bool { lock.withLock { marked } }
  func mark() { lock.withLock { marked = true } }
}
