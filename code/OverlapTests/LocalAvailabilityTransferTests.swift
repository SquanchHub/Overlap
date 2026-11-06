import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-availability-transfer.md.
@MainActor struct LocalAvailabilityTransferTests {
  private let day = CalendarDate(year: 2026, month: 11, day: 9)!
  private func directory() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  }

  @Test func exportRetainsTheSavedZoneUntilTheNextLocalEdit() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    LocalDayMarksStore(userID: "me", directory: directory, timeZoneID: "America/Chicago")
      .setMarks([540], on: day)
    let reopened = LocalDayMarksStore(
      userID: "me", directory: directory, timeZoneID: "America/Los_Angeles")
    #expect(reopened.availability(email: "a@wisc.edu").timeZoneID == "America/Chicago")
    reopened.setMarks([540, 600], on: day)
    #expect(reopened.availability(email: "a@wisc.edu").timeZoneID == "America/Los_Angeles")
  }

  @Test func explicitImportReplacesAndPersistsTheSameAccount() throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let source = UserAvailability(
      userId: "me", email: "a@wisc.edu", timeZoneID: "America/Chicago",
      days: [day: [540, 600], day.adding(days: 1): [660]])
    let transferred = try JSONDecoder().decode(
      UserAvailability.self, from: JSONEncoder().encode(source))
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([1200], on: day.adding(days: 2))
    try store.replaceAvailability(transferred)
    let reopened = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(reopened.availability(email: source.email) == source)
    #expect(reopened.marks(on: day.adding(days: 2)).isEmpty)
    #expect(reopened.syncStatus == .savedLocally)
  }

  @Test func anotherAccountsImportLeavesExistingSelectionsUntouched() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540], on: day)
    let other = UserAvailability(userId: "other", email: "", timeZoneID: "", days: [day: [600]])
    #expect(throws: LocalDayMarksStore.ImportError.self) { try store.replaceAvailability(other) }
    #expect(store.marks(on: day) == [540])
    #expect(LocalDayMarksStore(userID: "me", directory: directory).marks(on: day) == [540])
  }

  @Test func failedImportRestoresThePreviousInMemoryRecord() throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540], on: day)
    try FileManager.default.removeItem(at: directory)
    try Data("blocked directory".utf8).write(to: directory)
    let incoming = UserAvailability(userId: "me", email: "", timeZoneID: "UTC", days: [day: [600]])
    #expect(throws: (any Error).self) { try store.replaceAvailability(incoming) }
    #expect(store.marks(on: day) == [540])
    #expect(store.syncStatus == .failed)
  }
}
