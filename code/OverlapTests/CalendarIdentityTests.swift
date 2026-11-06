import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-stable-slot-identifiers.md.
@MainActor struct CalendarIdentityTests {
  private let zone = TimeZone(identifier: "America/Chicago")!
  private let now = ISO8601DateFormatter().date(from: "2026-11-09T14:00:00Z")!

  @Test func malformedAndRepeatedGridStartsCannotCreateDuplicateRowIDs() {
    let store = InMemoryDayMarksStore()
    let model = CalendarViewModel(
      store: store, now: now, timeZone: zone, slotMinutes: [660, 540, 660, -1, 1440, Int.max])
    #expect(model.rows.map(\.id) == [540, 660])
    model.toggle(minuteOfDay: 660)
    #expect(model.rows.last?.state == .free)
    #expect(store.marks(on: model.selectedDay) == [660])
  }

  @Test func inputOrderDoesNotChangeTimeIdentity() {
    let store = InMemoryDayMarksStore()
    let first = CalendarViewModel(
      store: store, now: now, timeZone: zone, slotMinutes: [660, 540, 600])
    first.toggle(minuteOfDay: 600)
    let second = CalendarViewModel(
      store: store, now: now, timeZone: zone, slotMinutes: [540, 600, 660])
    #expect(first.rows == second.rows)
    #expect(second.rows.first(where: { $0.id == 600 })?.state == .free)
  }

  @Test func navigationAndTimeZoneChangesPreserveCivilDateAndStartIDs() {
    let model = CalendarViewModel(store: InMemoryDayMarksStore(), now: now, timeZone: zone)
    let chosen = model.today.adding(days: 1)
    model.select(day: chosen)
    model.toggle(minuteOfDay: 540)
    let original = model.rows.map(\.id)
    model.showNextMonth()
    model.select(day: chosen)
    model.updateClock(now: now, timeZone: TimeZone(identifier: "America/Los_Angeles")!)
    #expect(model.selectedDay == chosen)
    #expect(model.rows.map(\.id) == original)
    #expect(model.rows.first(where: { $0.id == 540 })?.state == .free)
    #expect(model.badge(for: chosen) == .marked(count: 1))
  }
}
