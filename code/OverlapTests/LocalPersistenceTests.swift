import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-local-persistence.md.
@MainActor struct LocalPersistenceTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 9)!
  private func directory() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  }

  @Test func newStoreReadsSelectionsWrittenByThePreviousInstance() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540, 600], on: monday)
    #expect(store.syncStatus == .savedLocally)
    let reopened = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(reopened.marks(on: monday) == [540, 600])
    #expect(reopened.syncStatus == .savedLocally)
  }

  @Test func clearingTheLastMarkPersistsAnEmptyDay() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540], on: monday)
    store.setMarks([], on: monday)
    let reopened = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(reopened.marks(on: monday).isEmpty)
    #expect(reopened.markedDays(in: CalendarMonth(containing: monday)).isEmpty)
  }

  @Test func accountsUseDifferentSafePaths() throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    LocalDayMarksStore(userID: "../account/one", directory: directory).setMarks([540], on: monday)
    LocalDayMarksStore(userID: "account-two", directory: directory).setMarks([600], on: monday)
    #expect(
      LocalDayMarksStore(userID: "../account/one", directory: directory).marks(on: monday) == [540])
    #expect(
      LocalDayMarksStore(userID: "account-two", directory: directory).marks(on: monday) == [600])
    #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).count == 2)
  }

  @Test func corruptedFileIsPreservedRatherThanOverwritten() throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    LocalDayMarksStore(userID: "me", directory: directory).setMarks([540], on: monday)
    let file = try #require(
      FileManager.default.contentsOfDirectory(
        at: directory, includingPropertiesForKeys: nil
      ).first)
    let corrupted = Data("recoverable but invalid JSON".utf8)
    try corrupted.write(to: file)
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(store.marks(on: monday).isEmpty)
    #expect(store.syncStatus == .failed)
    store.setMarks([600], on: monday)
    #expect(try Data(contentsOf: file) == corrupted)
    #expect(store.syncStatus == .failed)
  }

  @Test func failedWriteIsReportedAndRetainsTheAttemptedSelection() throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    try Data("a file, not a directory".utf8).write(to: directory)
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540], on: monday)
    #expect(store.marks(on: monday) == [540])
    #expect(store.syncStatus == .failed)
  }

  @Test func wrongOwnerAndNewerFormatsAreNotOverwritten() throws {
    for invalidField in ["userID", "version"] {
      let directory = directory()
      defer { try? FileManager.default.removeItem(at: directory) }
      LocalDayMarksStore(userID: "me", directory: directory).setMarks([540], on: monday)
      let file = try #require(
        FileManager.default.contentsOfDirectory(
          at: directory, includingPropertiesForKeys: nil
        ).first)
      var fields = try #require(
        JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
      if invalidField == "userID" {
        fields[invalidField] = "someone-else"
      } else {
        fields[invalidField] = 99
      }
      let original = try JSONSerialization.data(withJSONObject: fields)
      try original.write(to: file)
      let store = LocalDayMarksStore(userID: "me", directory: directory)
      store.setMarks([600], on: monday)
      #expect(store.syncStatus == .failed)
      #expect(try Data(contentsOf: file) == original)
    }
  }
}
