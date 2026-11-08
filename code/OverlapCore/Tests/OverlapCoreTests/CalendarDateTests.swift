import Foundation
import Testing

@testable import OverlapCore

struct CalendarDateTests {
  private func instant(_ iso: String) throws -> Date {
    try #require(ISO8601DateFormatter().date(from: iso))
  }

  private func zone(_ identifier: String) throws -> TimeZone {
    try #require(TimeZone(identifier: identifier))
  }

  private func date(_ year: Int, _ month: Int, _ day: Int) throws -> CalendarDate {
    try #require(CalendarDate(year: year, month: month, day: day))
  }

  @Test(arguments: [
    (2026, 2, 30), (2026, 13, 1), (2026, 0, 1), (2026, 1, 0), (2027, 2, 29), (1899, 12, 31),
    (2101, 1, 1),
  ])
  func rejectsInvalidDates(year: Int, month: Int, day: Int) {
    #expect(CalendarDate(year: year, month: month, day: day) == nil)
  }

  @Test(arguments: [(2028, 2, 29), (2000, 2, 29), (1900, 1, 1), (2100, 12, 31), (2026, 11, 30)])
  func acceptsValidDates(year: Int, month: Int, day: Int) {
    #expect(CalendarDate(year: year, month: month, day: day) != nil)
  }

  @Test func weekdayMatchesRealCalendar() throws {
    #expect(try date(2026, 11, 1).weekday == 1)  // Sunday
    #expect(try date(2028, 2, 1).weekday == 3)  // Tuesday
    #expect(try date(2028, 2, 29).weekday == 3)  // Tuesday
    #expect(try date(2000, 1, 1).weekday == 7)  // Saturday
    #expect(try date(1900, 1, 1).weekday == 2)  // Monday
  }

  @Test func ordersChronologically() throws {
    #expect(try date(2026, 10, 31) < date(2026, 11, 1))
    #expect(try date(2026, 12, 31) < date(2027, 1, 1))
    #expect(try date(2026, 11, 2) > date(2026, 11, 1))
  }

  @Test func isoStringIsZeroPadded() throws {
    #expect(try date(2026, 3, 8).isoString == "2026-03-08")
    #expect(try date(1900, 1, 1).isoString == "1900-01-01")
  }

  @Test(arguments: ["2026-11-01", "2028-02-29", "1900-01-01", "2100-12-31"])
  func isoStringRoundTrips(text: String) throws {
    let parsed = try #require(CalendarDate(isoString: text))
    #expect(parsed.isoString == text)
  }

  @Test(arguments: [
    "2026-2-3", "2026-02-30", "26-02-03", "2026/02/03", "2026-02-03T00:00", " 2026-02-03", "",
    "２０２６-02-03", "1899-12-31",
  ])
  func isoParsingIsStrict(text: String) {
    #expect(CalendarDate(isoString: text) == nil)
  }

  @Test func codableUsesIsoString() throws {
    let value = try date(2026, 11, 1)
    let data = try JSONEncoder().encode([value])
    #expect(String(decoding: data, as: UTF8.self) == #"["2026-11-01"]"#)
    #expect(try JSONDecoder().decode([CalendarDate].self, from: data) == [value])
  }

  @Test func decodingInvalidStringThrows() {
    let data = Data(#"["2026-02-30"]"#.utf8)
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode([CalendarDate].self, from: data)
    }
  }

  @Test func addingDaysCrossesMonthYearAndLeapDay() throws {
    #expect(try date(2026, 10, 31).adding(days: 1) == date(2026, 11, 1))
    #expect(try date(2026, 12, 31).adding(days: 1) == date(2027, 1, 1))
    #expect(try date(2027, 1, 1).adding(days: -1) == date(2026, 12, 31))
    #expect(try date(2028, 2, 28).adding(days: 1) == date(2028, 2, 29))
    #expect(try date(2028, 2, 29).adding(days: 1) == date(2028, 3, 1))
    #expect(try date(2027, 2, 28).adding(days: 1) == date(2027, 3, 1))
    #expect(try date(2026, 11, 1).adding(days: 365) == date(2027, 11, 1))
    #expect(try date(2026, 11, 1).adding(days: 0) == date(2026, 11, 1))
  }

  @Test func chicagoFallBackDayIsTwentyFiveHoursLong() throws {
    let chicago = try zone("America/Chicago")
    #expect(try CalendarDate(instant("2026-11-01T05:30:00Z"), in: chicago) == date(2026, 11, 1))
    #expect(try CalendarDate(instant("2026-11-02T05:30:00Z"), in: chicago) == date(2026, 11, 1))
  }

  @Test func chicagoSpringForward() throws {
    let chicago = try zone("America/Chicago")
    #expect(try CalendarDate(instant("2026-03-08T06:30:00Z"), in: chicago) == date(2026, 3, 8))
    #expect(try CalendarDate(instant("2026-03-09T06:30:00Z"), in: chicago) == date(2026, 3, 9))
  }

  @Test func sameInstantIsDifferentDayInDifferentZones() throws {
    let moment = try instant("2026-11-01T03:00:00Z")
    #expect(try CalendarDate(moment, in: zone("America/Chicago")) == date(2026, 10, 31))
    #expect(try CalendarDate(moment, in: zone("Asia/Tokyo")) == date(2026, 11, 1))
  }

  @Test func havanaDayWithoutMidnightDoesNotCrash() throws {
    // Havana skips 00:00-01:00 on 2026-03-08; 05:00Z is 01:00 local.
    let havana = try zone("America/Havana")
    #expect(try CalendarDate(instant("2026-03-08T05:00:00Z"), in: havana) == date(2026, 3, 8))
  }

  @Test func instantUsesWallClockOnDstDays() throws {
    let chicago = try zone("America/Chicago")
    let fallBack = try date(2026, 11, 1).instant(minuteOfDay: 540, in: chicago)
    let springForward = try date(2026, 3, 8).instant(minuteOfDay: 540, in: chicago)
    #expect(try fallBack == instant("2026-11-01T15:00:00Z"))
    #expect(try springForward == instant("2026-03-08T14:00:00Z"))
  }

  @Test(arguments: [-1, 1440, 5000])
  func instantRejectsMinutesOutsideTheDay(minute: Int) throws {
    #expect(try date(2026, 11, 1).instant(minuteOfDay: minute, in: zone("America/Chicago")) == nil)
  }

  @Test func instantRoundTripsToTheSameDay() throws {
    let tokyo = try zone("Asia/Tokyo")
    let day = try date(2026, 11, 1)
    let noon = try #require(day.instant(minuteOfDay: 720, in: tokyo))
    #expect(CalendarDate(noon, in: tokyo) == day)
  }
}
