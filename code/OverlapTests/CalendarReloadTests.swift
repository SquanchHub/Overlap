import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-load-saved-availability.md.
@MainActor struct CalendarReloadTests {
  private let zone = TimeZone(identifier: "America/Chicago")!
  private let now = ISO8601DateFormatter().date(from: "2026-11-09T14:00:00Z")!
  private func directory() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  }

  @Test func reopeningRestoresRowsBadgesAndBulkState() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let first = CalendarViewModel(
      store: LocalDayMarksStore(userID: "me", directory: directory), now: now, timeZone: zone)
    first.toggle(minuteOfDay: 540)
    first.toggle(minuteOfDay: 600)
    let reopened = CalendarViewModel(
      store: LocalDayMarksStore(userID: "me", directory: directory), now: now, timeZone: zone)
    #expect(reopened.rows.filter { $0.state == .free }.map(\.minuteOfDay) == [540, 600])
    #expect(reopened.badge(for: reopened.selectedDay) == .marked(count: 2))
    #expect(reopened.bulkAction == .selectAll)
    #expect(reopened.syncStatus == .savedLocally)
  }

  @Test func firstEditAfterReopeningPreservesOtherSavedDates() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let day = CalendarDate(now, in: zone)
    let first = LocalDayMarksStore(userID: "me", directory: directory)
    first.setMarks([540], on: day)
    first.setMarks([600], on: day.adding(days: 1))
    let reopened = CalendarViewModel(
      store: LocalDayMarksStore(userID: "me", directory: directory), now: now, timeZone: zone)
    reopened.select(day: day.adding(days: 1))
    reopened.toggle(minuteOfDay: 660)
    let check = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(check.marks(on: day) == [540])
    #expect(check.marks(on: day.adding(days: 1)) == [600, 660])
  }

  @Test func signingIntoAnotherAccountDoesNotRestoreTheFirstAccountsMarks() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let first = CalendarViewModel(
      store: LocalDayMarksStore(userID: "one", directory: directory), now: now, timeZone: zone)
    first.toggle(minuteOfDay: 540)
    let second = CalendarViewModel(
      store: LocalDayMarksStore(userID: "two", directory: directory), now: now, timeZone: zone)
    #expect(second.rows.allSatisfy { $0.state == .notFree })
    #expect(second.badge(for: second.selectedDay) == .none)
  }
}
