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
    #expect(try CalendarSlots.isPast(day: day, minuteOfDay: 540, now: instant("2026-11-04T15:00:01Z"), in: chicago))
    #expect(try !CalendarSlots.isPast(day: day, minuteOfDay: 540, now: instant("2026-11-04T15:00:00Z"), in: chicago))
    #expect(try !CalendarSlots.isPast(day: day, minuteOfDay: 540, now: instant("2026-11-04T14:59:59Z"), in: chicago))
  }

  @Test func slotWithoutAnInstantCountsAsPast() throws {
    let now = try instant("2026-11-04T12:00:00Z")
    #expect(try CalendarSlots.isPast(day: date(2027, 1, 1), minuteOfDay: 1440, now: now, in: chicago))
  }

  @Test func openMinutesOnPastTodayAndFutureDays() throws {
    let now = try instant("2026-11-04T17:30:00Z")  // 11:30 AM in Chicago
    let minutes = CalendarSlots.hourlyNineToNine
    #expect(try CalendarSlots.openMinutes(day: date(2026, 11, 3), minutes: minutes, now: now, in: chicago).isEmpty)
    #expect(
      try CalendarSlots.openMinutes(day: date(2026, 11, 4), minutes: minutes, now: now, in: chicago)
        == [720, 780, 840, 900, 960, 1020, 1080, 1140, 1200])
    #expect(try CalendarSlots.openMinutes(day: date(2026, 11, 5), minutes: minutes, now: now, in: chicago) == minutes)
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
