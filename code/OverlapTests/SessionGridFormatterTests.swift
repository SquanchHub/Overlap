import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md
// and docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md.

// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-final-time-banner.md.

/// T-22: text shown by the Session screen's grid and day list (design.md §2.2, §2.3).
struct SessionGridFormatterTests {
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-23")
  private let locale = Locale(identifier: "en_US")
  private var formatter: SessionGridFormatter { SessionGridFormatter(grid: grid, locale: locale) }

  /// Foundation puts a narrow no-break space before "AM"/"PM".
  private func plain(_ text: String) -> String {
    text.replacingOccurrences(of: "\u{202F}", with: " ")
  }

  @Test func dayHeadersUseTheSessionTimeZone() {
    #expect(formatter.weekday(day: 0) == "Mon")
    #expect(formatter.dayOfMonth(day: 0) == "23")
    #expect(formatter.weekday(day: 6) == "Sun")
    #expect(formatter.dayOfMonth(day: 6) == "29")
  }

  @Test func timeLabelsFollowTheGridRows() {
    #expect(plain(formatter.time(slotOfDay: 0)) == "8:00 AM")
    #expect(plain(formatter.time(slotOfDay: 1)) == "8:30 AM")
    #expect(plain(formatter.time(slotOfDay: grid.slotsPerDay - 1)) == "9:30 PM")
  }

  @Test func slotDescriptionNamesTheFullDayAndTime() {
    // Slot 2 of day 1: Tuesday, 9:00 AM.
    let slot = grid.slotIndex(day: 1, slotOfDay: 2)
    #expect(plain(formatter.slotDescription(slot)) == "Tuesday, November 24, 9:00 AM")
  }

  @Test func shortDescriptionForRecommendedTimes() {
    // T-26: slot 2 of day 1 is Tuesday, 9:00 AM; slot 1 of day 6 is Sunday, 8:30 AM.
    #expect(
      plain(formatter.shortDescription(grid.slotIndex(day: 1, slotOfDay: 2)))
        == "Tue, Nov 24, 9:00 AM")
    #expect(
      plain(formatter.shortDescription(grid.slotIndex(day: 6, slotOfDay: 1)))
        == "Sun, Nov 29, 8:30 AM")
  }

  @Test func finalTimeIncludesBothEndsAndRejectsInvalidSlots() {
    let slot = grid.slotIndex(day: 1, slotOfDay: 2)
    #expect(plain(formatter.slotRangeDescription(slot) ?? "") == "Tue, Nov 24, 9:00 AM – 9:30 AM")
    #expect(formatter.slotRangeDescription(-1) == nil)
    #expect(formatter.slotRangeDescription(grid.slotCount) == nil)
    let invalid = SessionGridFormatter(grid: GridSpec(timeZoneID: "bad", startDate: "bad"))
    #expect(invalid.slotRangeDescription(0) == nil)
  }

  @Test func timeZoneNoteOnlyWhenTheDeviceDiffers() {
    #expect(formatter.timeZoneName(device: TimeZone(identifier: "America/Chicago")!) == nil)
    #expect(
      formatter.timeZoneName(device: TimeZone(identifier: "America/New_York")!)
        == "Central Time (Chicago)")
    let newYork = SessionGridFormatter(
      grid: GridSpec(timeZoneID: "America/New_York", startDate: "2026-11-23"), locale: locale)
    #expect(
      newYork.timeZoneName(device: TimeZone(identifier: "America/Chicago")!)
        == "Eastern Time (New York)")
  }

  @Test func initialDayIsTodayWhenInsideTheGrid() {
    let wednesdayNoon = grid.interval(of: grid.slotIndex(day: 2, slotOfDay: 8)).start
    #expect(formatter.initialDay(now: wednesdayNoon) == 2)
  }

  @Test func initialDayIsTheFirstDayOutsideTheGrid() {
    let before = grid.interval(of: 0).start.addingTimeInterval(-3 * 86_400)
    let after = grid.interval(of: grid.slotCount - 1).end.addingTimeInterval(3 * 86_400)
    #expect(formatter.initialDay(now: before) == 0)
    #expect(formatter.initialDay(now: after) == 0)
  }

  @Test func slotHasStartedOnlyAtOrAfterItsStart() {
    let start = grid.interval(of: 5).start
    #expect(!formatter.hasStarted(5, now: start.addingTimeInterval(-1)))
    #expect(formatter.hasStarted(5, now: start))
  }
}
