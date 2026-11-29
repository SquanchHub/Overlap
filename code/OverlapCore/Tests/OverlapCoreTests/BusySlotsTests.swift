// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.
import Foundation
import Testing

@testable import OverlapCore

/// T-25a: turning calendar busy times into grid slots (AC-17, AC-14).
/// See design.md §4.4 "Import from calendar" and the BusySlots row of §5.3.
struct BusySlotsTests {
  /// Nov 16, 2026 in Chicago, 8:00 AM to 10:00 PM in 30-minute slots: 28 per day, 196 in all.
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-16")

  private func start(_ slot: Int) -> Date { grid.interval(of: slot).start }
  private func minutes(_ count: Double) -> TimeInterval { count * 60 }

  @Test func anEventCoveringOneSlotMarksOnlyThatSlot() {
    let event = grid.interval(of: 3)
    #expect(BusySlots.busySlots([event], grid: grid) == [3])
  }

  @Test func aPartialOverlapMarksTheSlotBusy() {
    // 8:10 to 8:20 AM sits inside slot 0; 9:20 to 9:40 AM crosses slots 2 and 3.
    let inside = DateInterval(start: start(0) + minutes(10), duration: minutes(10))
    let crossing = DateInterval(start: start(2) + minutes(20), duration: minutes(20))
    #expect(BusySlots.busySlots([inside, crossing], grid: grid) == [0, 2, 3])
  }

  @Test func touchingASlotEdgeIsNotAnOverlap() {
    // Ends exactly when slot 5 starts, and starts exactly when slot 5 ends.
    let before = DateInterval(start: start(5) - minutes(30), end: start(5))
    let after = DateInterval(start: grid.interval(of: 5).end, duration: minutes(30))
    #expect(BusySlots.busySlots([before, after], grid: grid) == [4, 6])
  }

  @Test func aLongEventMarksEverySlotItCovers() {
    let event = DateInterval(start: start(10), end: grid.interval(of: 14).end)
    #expect(BusySlots.busySlots([event], grid: grid) == Set(10...14))
  }

  @Test func eventsOutsideTheGridAreIgnored() {
    let dayBefore = DateInterval(start: start(0) - 24 * 3600, duration: 3600)
    let afterGrid = DateInterval(start: grid.fullInterval().end + 3600, duration: 3600)
    // 6:00 to 7:00 AM on the first day, before the day's first slot.
    let earlyMorning = DateInterval(start: start(0) - 2 * 3600, duration: 3600)
    #expect(BusySlots.busySlots([dayBefore, afterGrid, earlyMorning], grid: grid).isEmpty)
  }

  @Test func anOvernightEventMarksOnlySlotsInsideEachDay() {
    // 9:00 PM on day 0 to 9:00 AM on day 1: the last two slots of day 0, the first two of day 1.
    let lastTwoOfDay0 = grid.slotIndex(day: 0, slotOfDay: 26)
    let event = DateInterval(
      start: start(lastTwoOfDay0), end: start(grid.slotIndex(day: 1, slotOfDay: 2)))
    #expect(BusySlots.busySlots([event], grid: grid) == [26, 27, 28, 29])
  }

  @Test func overlappingEventsCountOnce() {
    let a = DateInterval(start: start(1), duration: minutes(60))
    let b = DateInterval(start: start(2), duration: minutes(30))
    #expect(BusySlots.busySlots([a, b, a], grid: grid) == [1, 2])
  }

  @Test func freeSlotsIsTheComplement() {
    let events = [
      DateInterval(start: start(0) + minutes(5), duration: minutes(5)),
      DateInterval(start: start(50), end: grid.interval(of: 52).end),
    ]
    let busy = BusySlots.busySlots(events, grid: grid)
    let free = BusySlots.freeSlots(busy: events, grid: grid)
    #expect(busy.isDisjoint(with: free))
    #expect(busy.union(free) == Set(0..<grid.slotCount))
    #expect(free.count == grid.slotCount - 4)
  }

  @Test func noEventsMeansEverySlotIsFree() {
    #expect(BusySlots.busySlots([], grid: grid).isEmpty)
    #expect(BusySlots.freeSlots(busy: [], grid: grid) == Set(0..<196))
  }

  @Test func aDSTWeekUsesWallClockSlots() {
    // US clocks fall back on Sunday Nov 1, 2026. A 9:00 to 9:30 AM event on Nov 2 is slot 2 of day 1.
    let dstGrid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/Chicago")!
    let nineAM = calendar.date(from: DateComponents(year: 2026, month: 11, day: 2, hour: 9))!
    let event = DateInterval(start: nineAM, duration: 30 * 60)
    #expect(
      BusySlots.busySlots([event], grid: dstGrid) == [dstGrid.slotIndex(day: 1, slotOfDay: 2)])
  }

  @Test func anInvalidGridGivesNoSlots() {
    var invalid = grid
    invalid.slotMinutes = 0
    let event = DateInterval(start: start(0), duration: 3600)
    #expect(BusySlots.busySlots([event], grid: invalid).isEmpty)
    #expect(BusySlots.freeSlots(busy: [event], grid: invalid).isEmpty)
  }
}
