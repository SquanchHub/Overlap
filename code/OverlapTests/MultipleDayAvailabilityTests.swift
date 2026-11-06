import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-multiple-day-availability.md.
@MainActor struct MultipleDayAvailabilityTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 9)!
  private func directory() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  }

  @Test func repeatedWritesKeepOneRecordPerDateAcrossMonths() throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let december = CalendarDate(year: 2026, month: 12, day: 1)!
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540, 600], on: monday)
    store.setMarks([600, 660], on: monday)
    store.setMarks([720, 780], on: december)
    let reopened = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(reopened.marks(on: monday) == [600, 660])
    #expect(reopened.marks(on: december) == [720, 780])
    #expect(reopened.markedDays(in: CalendarMonth(containing: monday)) == [monday: 2])
    #expect(reopened.markedDays(in: CalendarMonth(containing: december)) == [december: 2])
    let file = try #require(
      FileManager.default.contentsOfDirectory(
        at: directory, includingPropertiesForKeys: nil
      ).first)
    let fields = try #require(
      JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
    #expect((fields["days"] as? [[String: Any]])?.count == 2)
    reopened.setMarks([], on: monday)
    #expect(
      LocalDayMarksStore(userID: "me", directory: directory).marks(on: december) == [720, 780])
  }

  @Test func bulkClearRetainsPastMarksAndOtherDatesAfterReopening() {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let zone = TimeZone(identifier: "America/Chicago")!
    let now = ISO8601DateFormatter().date(from: "2026-11-09T16:30:00Z")!
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540, 600], on: monday)
    store.setMarks([900], on: monday.adding(days: 1))
    let model = CalendarViewModel(store: store, now: now, timeZone: zone)
    model.performBulkAction()
    model.performBulkAction()
    let reopened = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(reopened.marks(on: monday) == [540, 600])
    #expect(reopened.marks(on: monday.adding(days: 1)) == [900])
  }

  @Test func repeatedImportedDatesCollapseBeforeTheNextSave() throws {
    let directory = directory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let store = LocalDayMarksStore(userID: "me", directory: directory)
    store.setMarks([540], on: monday)
    let file = try #require(
      FileManager.default.contentsOfDirectory(
        at: directory, includingPropertiesForKeys: nil
      ).first)
    var fields = try #require(
      JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
    fields["days"] = [
      ["date": monday.isoString, "availableMinutes": [540]],
      ["date": monday.isoString, "availableMinutes": [600, 600]],
    ]
    try JSONSerialization.data(withJSONObject: fields).write(to: file)
    let reopened = LocalDayMarksStore(userID: "me", directory: directory)
    #expect(reopened.marks(on: monday) == [600])
    reopened.setMarks([600, 660], on: monday)
    let saved = try #require(
      JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
    #expect((saved["days"] as? [[String: Any]])?.count == 1)
  }
}
