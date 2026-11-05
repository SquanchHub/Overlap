import Foundation
import Testing

@testable import OverlapCore

struct CalendarSlotsTests {
  private let chicago = TimeZone(identifier: "America/Chicago")!

  private func date(_ year: Int, _ month: Int, _ day: Int) throws -> CalendarDate {
    try #require(CalendarDate(year: year, month: month, day: day))
  }

  private func instant(_ iso: String) throws -> Date {
    try #require(ISO8601DateFormatter().date(from: iso))
  }

  private func isPast(_ day: CalendarDate, _ minute: Int, at now: String) throws -> Bool {
    CalendarSlots.isPast(day: day, minuteOfDay: minute, now: try instant(now), in: chicago)
  }

  private func open(_ day: CalendarDate, now: Date) -> [Int] {
    let minutes = CalendarSlots.hourlyNineToNine
    return CalendarSlots.openMinutes(day: day, minutes: minutes, now: now, in: chicago)
  }

  @Test func hourlyListStartsAtNineAndEndsAtEight() {
    let minutes = CalendarSlots.hourlyNineToNine
    #expect(minutes.count == 12)
    #expect(minutes.first == 540)
    #expect(minutes.last == 1200)
    #expect(zip(minutes, minutes.dropFirst()).allSatisfy { $1 - $0 == 60 })
  }

  @Test func slotIsPastOnlyOnceItHasStarted() throws {
    let day = try date(2026, 11, 4)
    // 9:00 AM in Chicago on Nov 4 is 15:00Z.
    #expect(try isPast(day, 540, at: "2026-11-04T15:00:01Z"))
    #expect(try !isPast(day, 540, at: "2026-11-04T15:00:00Z"))
    #expect(try !isPast(day, 540, at: "2026-11-04T14:59:59Z"))
  }

  @Test func slotWithoutAnInstantCountsAsPast() throws {
    #expect(try isPast(date(2027, 1, 1), 1440, at: "2026-11-04T12:00:00Z"))
  }

  @Test func openMinutesOnPastTodayAndFutureDays() throws {
    let now = try instant("2026-11-04T17:30:00Z")  // 11:30 AM in Chicago
    #expect(try open(date(2026, 11, 3), now: now).isEmpty)
    let afterNoon = [720, 780, 840, 900, 960, 1020, 1080, 1140, 1200]
    #expect(try open(date(2026, 11, 4), now: now) == afterNoon)
    #expect(try open(date(2026, 11, 5), now: now) == CalendarSlots.hourlyNineToNine)
  }

  @Test func bulkActionRules() {
    #expect(CalendarSlots.bulkAction(marked: [540], open: []) == .unavailable)
    #expect(CalendarSlots.bulkAction(marked: [], open: [600, 660]) == .selectAll)
    #expect(CalendarSlots.bulkAction(marked: [600], open: [600, 660]) == .selectAll)
    #expect(CalendarSlots.bulkAction(marked: [600, 660], open: [600, 660]) == .clear)
    // A marked past minute (540) does not make the open set complete.
    #expect(CalendarSlots.bulkAction(marked: [540, 600], open: [600, 660]) == .selectAll)
    #expect(CalendarSlots.bulkAction(marked: [540, 600, 660], open: [600, 660]) == .clear)
  }

  @Test func applyingKeepsPastMarks() {
    let open = [600, 660]
    #expect(CalendarSlots.applying(.selectAll, to: [540], open: open) == [540, 600, 660])
    #expect(CalendarSlots.applying(.clear, to: [540, 600, 660], open: open) == [540])
    #expect(CalendarSlots.applying(.unavailable, to: [540, 600], open: open) == [540, 600])
  }
}
