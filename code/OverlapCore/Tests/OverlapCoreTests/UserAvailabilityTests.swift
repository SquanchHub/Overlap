// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-05-arsalan-ahmad-t17-availability.md.
import Foundation
import Testing

@testable import OverlapCore

struct UserAvailabilityTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 9)!

  @Test func parsesWellFormedFields() throws {
    let fields: [String: Any] = [
      "userId": "uid1", "email": "a@wisc.edu", "timeZoneID": "America/Chicago",
      "days": ["2026-11-09": [540, 600], "2026-11-10": [1200]],
    ]
    let record = try #require(UserAvailability(documentID: "uid1", fields: fields))
    #expect(record.email == "a@wisc.edu")
    #expect(record.timeZoneID == "America/Chicago")
    #expect(record.marks(on: monday) == [540, 600])
    #expect(record.days.count == 2)
  }

  @Test func rejectsAMismatchedUserID() {
    #expect(UserAvailability(documentID: "uid1", fields: ["userId": "uid2"]) == nil)
    #expect(UserAvailability(documentID: "uid1", fields: [:]) == nil)
  }

  @Test func skipsMalformedEntries() throws {
    let fields: [String: Any] = [
      "userId": "uid1",
      "days": [
        "2026-11-09": [540, -60, 1440, "600", 660.5, 720],
        "2026-02-30": [540],  // no such date
        "next monday": [540],
        "2026-11-11": "540",  // not a list
        "2026-11-12": [Int](),  // empty day
      ],
    ]
    let record = try #require(UserAvailability(documentID: "uid1", fields: fields))
    #expect(record.marks(on: monday) == [540, 720])
    #expect(record.days.count == 1)
    #expect(record.email == "")
  }

  @Test func missingDaysMeansEmpty() throws {
    let record = try #require(UserAvailability(documentID: "uid1", fields: ["userId": "uid1"]))
    #expect(record.isEmpty)
    #expect(record.marks(on: monday).isEmpty)
  }

  @Test func initializerDropsEmptyDays() {
    let record = UserAvailability(
      userId: "u", email: "", timeZoneID: "", days: [monday: [], monday.adding(days: 1): [540]])
    #expect(record.days.count == 1)
  }

  @Test func storedMinutesAreSortedAndInRange() {
    #expect(UserAvailability.storedMinutes([1200, 540, 600, -1, 1440]) == [540, 600, 1200])
    #expect(UserAvailability.storedMinutes([]).isEmpty)
  }
}
