import Foundation

// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.
/// Turns calendar busy times into session grid slots for calendar import (T-25a, AC-17, AC-14).
/// Only `DateInterval`s come in, so event details never reach this code. See design.md §4.4.
public enum BusySlots {
  /// The slots that overlap at least one busy interval.
  ///
  /// Uses the same overlap rule as `GridSpec.slots(overlapping:)`: an interval that only touches
  /// a slot's start or end doesn't overlap it. Intervals outside the grid are ignored.
  /// An invalid grid gives `[]`.
  public static func busySlots(_ busy: [DateInterval], grid: GridSpec) -> Set<Int> {
    guard grid.isValid, !busy.isEmpty else { return [] }
    let full = grid.fullInterval()
    let relevant = busy.filter { $0.start < full.end && full.start < $0.end }
    guard !relevant.isEmpty else { return [] }
    // Each slot's interval is computed once, however many events there are.
    var result: Set<Int> = []
    for slot in 0..<grid.slotCount {
      let slotInterval = grid.interval(of: slot)
      if relevant.contains(where: { slotInterval.start < $0.end && $0.start < slotInterval.end }) {
        result.insert(slot)
      }
    }
    return result
  }

  /// Every slot in the grid that doesn't overlap a busy interval. An invalid grid gives `[]`.
  public static func freeSlots(busy: [DateInterval], grid: GridSpec) -> Set<Int> {
    guard grid.isValid else { return [] }
    return Set(0..<grid.slotCount).subtracting(busySlots(busy, grid: grid))
  }
}
