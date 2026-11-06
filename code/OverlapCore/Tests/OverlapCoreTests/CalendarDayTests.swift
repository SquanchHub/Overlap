import Foundation
import Testing

@testable import OverlapCore

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-day-model.md.
struct CalendarDayTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 9)!

  @Test func selectingAndClearingNeverDuplicatesAMinute() {
    var day = CalendarDay(date: monday)
    day.setAvailable(true, at: 540)
    day.setAvailable(true, at: 540)
    day.setAvailable(true, at: 600)
    #expect(day.availableMinutes == [540, 600])
    day.setAvailable(false, at: 540)
    #expect(day.availableMinutes == [600])
    day.setAvailable(false, at: 600)
    #expect(day.availableMinutes.isEmpty)
    #expect(day.id == monday)
  }

  @Test func invalidMinutesAreIgnored() {
    var day = CalendarDay(date: monday, availableMinutes: [-1, 540, 1440])
    day.setAvailable(true, at: Int.max)
    day.setAvailable(true, at: Int.min)
    #expect(day.availableMinutes == [540])
  }

  @Test func serializedDayRestoresTheSameSelections() throws {
    let day = CalendarDay(date: monday, availableMinutes: [600, 540])
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let data = try encoder.encode(day)
    #expect(
      String(decoding: data, as: UTF8.self)
        == "{\"availableMinutes\":[540,600],\"date\":\"2026-11-09\"}")
    #expect(try JSONDecoder().decode(CalendarDay.self, from: data) == day)
    let malformed = Data("{\"date\":\"2026-02-30\",\"availableMinutes\":[540]}".utf8)
    #expect(throws: (any Error).self) {
      try JSONDecoder().decode(CalendarDay.self, from: malformed)
    }
  }

  @Test func accountBridgeRetainsOtherDaysAndFirebaseCompatibility() throws {
    let tuesday = monday.adding(days: 1)
    var record = UserAvailability(
      userId: "user1", email: "person@wisc.edu", timeZoneID: "America/Chicago",
      days: [monday: [540], tuesday: [600]])
    var day = record.calendarDay(on: monday)
    day.setAvailable(true, at: 660)
    record.setDay(day)
    #expect(record.marks(on: monday) == [540, 660])
    #expect(record.marks(on: tuesday) == [600])
    #expect(record.days.count == 2)
    #expect(record.userId == "user1")
    #expect(record.email == "person@wisc.edu")
    #expect(record.timeZoneID == "America/Chicago")
    let restored = try #require(
      UserAvailability(
        documentID: record.userId,
        fields: [
          "userId": record.userId, "email": record.email, "timeZoneID": record.timeZoneID,
          "days": Dictionary(
            uniqueKeysWithValues: record.days.map {
              ($0.key.isoString, UserAvailability.storedMinutes($0.value))
            }),
        ]))
    #expect(restored == record)
    record.setDay(CalendarDay(date: monday))
    #expect(record.days[monday] == nil)
    #expect(record.calendarDay(on: monday).availableMinutes.isEmpty)
    #expect(record.marks(on: tuesday) == [600])
  }
}
