import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-calendar-backend-integration.md.
@MainActor struct AvailabilityIntegrationTests {
  private let zone = TimeZone(identifier: "America/Chicago")!
  private let now = ISO8601DateFormatter().date(from: "2026-11-09T14:00:00Z")!
  private var day: CalendarDate { CalendarDate(now, in: zone) }
  private func directory() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  }

  @Test func dayStoreAdaptersWorkWithBothStoreImplementations() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let stores: [any DayMarksStore] = [
      InMemoryDayMarksStore(), LocalDayMarksStore(userID: "me", directory: directory),
    ]
    for store in stores {
      let selected = CalendarDay(date: day, availableMinutes: [540, 600, -1, 1440])
      store.setDay(selected)
      #expect(store.calendarDay(on: day) == selected)
      #expect(store.marks(on: day) == [540, 600])
      store.setDay(CalendarDay(date: day))
      #expect(store.calendarDay(on: day).availableMinutes.isEmpty)
    }
  }

  @Test func savedCalendarAndBackendFieldsBuildTheExpectedComparison() async throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let calendar = CalendarViewModel(
      store: LocalDayMarksStore(userID: "me", directory: directory), now: now, timeZone: zone)
    calendar.toggle(minuteOfDay: 540)
    calendar.toggle(minuteOfDay: 600)
    let first = UserAvailability(
      userId: "a", email: "a@wisc.edu", timeZoneID: zone.identifier, days: [day: [540]])
    let second = UserAvailability(
      userId: "b", email: "b@wisc.edu", timeZoneID: zone.identifier, days: [day: [600]])
    let backendRecords = try [first, second].map {
      try #require(UserAvailability(documentID: $0.userId, fields: $0.documentFields))
    }
    let comparison = CompareViewModel(
      directory: LocalAvailabilityDirectory(
        userID: "me", email: "me@wisc.edu", directory: directory, additionalRecords: backendRecords),
      currentUserID: "me", now: now, timeZone: zone)
    await comparison.start()
    #expect(comparison.loadState == .loaded)
    #expect(comparison.people.first?.isYou == true)
    #expect(comparison.rows[0].overlap.freeCount == 2)
    #expect(comparison.rows[0].overlap.totalCount == 3)
    comparison.toggle(personID: "b")
    #expect(comparison.rows[0].overlap.level == .full)
    #expect(comparison.rows[1].overlap.level == .partial)
  }

  @Test func localDirectoryReadsAtSubscriptionAndKeepsOnlyTheSavedCurrentUser() async throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let stale = UserAvailability(userId: "me", email: "old", timeZoneID: "UTC", days: [day: [1200]])
    let source = LocalAvailabilityDirectory(
      userID: "me", email: "me@wisc.edu", directory: directory, additionalRecords: [stale])
    LocalDayMarksStore(userID: "me", directory: directory).setMarks([540], on: day)
    var records: [UserAvailability] = []
    for try await snapshot in source.allAvailability() { records = snapshot }
    #expect(records.count == 1)
    #expect(records.first?.marks(on: day) == [540])
    #expect(records.first?.email == "me@wisc.edu")
  }

  @Test func comparisonReportsUnreadableLocalDataAsAFailure() async throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    LocalDayMarksStore(userID: "me", directory: directory).setMarks([540], on: day)
    let file = try #require(
      FileManager.default.contentsOfDirectory(
        at: directory, includingPropertiesForKeys: nil
      ).first)
    try Data("invalid JSON".utf8).write(to: file)
    let model = CompareViewModel(
      directory: LocalAvailabilityDirectory(
        userID: "me", email: "", directory: directory, additionalRecords: []),
      currentUserID: "me", now: now, timeZone: zone)
    await model.start()
    #expect(model.loadState == .failed)
  }

  @Test func reopeningComparisonLoadsEditsMadeSinceItsPreviousVisit() async {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let source = LocalAvailabilityDirectory(
      userID: "me", email: "me@wisc.edu", directory: directory, additionalRecords: [])
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540], on: day)
    let first = CompareViewModel(directory: source, currentUserID: "me", now: now, timeZone: zone)
    await first.start()
    #expect(first.rows[0].overlap.freeCount == 1)
    store.setMarks([], on: day)
    let second = CompareViewModel(directory: source, currentUserID: "me", now: now, timeZone: zone)
    await second.start()
    #expect(second.rows[0].overlap.freeCount == 0)
    #expect(second.unmarkedSelection.count == 1)
  }
}
