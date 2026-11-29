import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md
// and docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md (`shortDescription`).

// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-final-time-banner.md.

/// Text for the Session screen's grid and day list (T-22, design.md §2.2 and §2.3).
/// Every date is shown in the session's time zone, not the device's.
///
/// The per-slot labels are built once, in `init`, so redrawing the grid after a tap doesn't
/// repeat the date math for every cell. Keep one formatter per grid (see `SessionView`).
struct SessionGridFormatter {
  let grid: GridSpec
  let locale: Locale
  let timeZone: TimeZone
  private let descriptions: [String]
  private let times: [String]

  init(grid: GridSpec, locale: Locale = .current) {
    self.grid = grid
    self.locale = locale
    timeZone = TimeZone(identifier: grid.timeZoneID) ?? .current
    guard grid.isValid else {
      descriptions = []
      times = []
      return
    }
    var style = Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian))
    style.timeZone = timeZone
    let starts = (0..<grid.slotCount).map { grid.interval(of: $0).start }
    times = starts.prefix(grid.slotsPerDay).map { $0.formatted(style.hour().minute()) }
    descriptions = starts.map { start in
      let date = start.formatted(style.weekday(.wide).month(.wide).day())
      return "\(date), \(start.formatted(style.hour().minute()))"
    }
  }

  /// "Tue"
  func weekday(day: Int) -> String {
    dayStart(day).formatted(style.weekday(.abbreviated))
  }

  /// "24"
  func dayOfMonth(day: Int) -> String {
    dayStart(day).formatted(style.day())
  }

  /// "8:00 AM"
  func time(slotOfDay: Int) -> String {
    times[slotOfDay]
  }

  /// "Tuesday, November 24, 9:00 AM", the start of an accessibility label.
  func slotDescription(_ slot: Int) -> String {
    descriptions[slot]
  }

  /// "Tue, Nov 24, 9:00 AM", for a recommended time (T-26). Built on demand, since only up
  /// to three are shown.
  func shortDescription(_ slot: Int) -> String {
    let start = grid.interval(of: slot).start
    let date = start.formatted(style.weekday(.abbreviated).month(.abbreviated).day())
    return "\(date), \(start.formatted(style.hour().minute()))"
  }

  /// Validated date and full interval for the banner and confirmation dialog.
  func slotRangeDescription(_ slot: Int) -> String? {
    guard grid.isValid, (0..<grid.slotCount).contains(slot) else { return nil }
    let interval = grid.interval(of: slot)
    return "\(shortDescription(slot)) – \(interval.end.formatted(style.hour().minute()))"
  }

  /// "Central Time (Chicago)" when the session's time zone differs from the device's; else nil.
  func timeZoneName(device: TimeZone) -> String? {
    guard device.identifier != timeZone.identifier else { return nil }
    let name = timeZone.localizedName(for: .generic, locale: locale) ?? timeZone.identifier
    let city = timeZone.identifier.split(separator: "/").last.map {
      $0.replacingOccurrences(of: "_", with: " ")
    }
    return city.map { "\(name) (\($0))" } ?? name
  }

  /// The day to show first: today if it is in the grid, otherwise the first day.
  func initialDay(now: Date) -> Int {
    let today = GridSpec.dayString(now, in: timeZone)
    return (0..<grid.dayCount).first { GridSpec.dayString(dayStart($0), in: timeZone) == today }
      ?? 0
  }

  /// Slots that have started can't be picked as the final time (design.md §2.2).
  func hasStarted(_ slot: Int, now: Date) -> Bool {
    grid.interval(of: slot).start <= now
  }

  private func dayStart(_ day: Int) -> Date {
    grid.interval(of: grid.slotIndex(day: day, slotOfDay: 0)).start
  }

  private var style: Date.FormatStyle {
    var style = Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian))
    style.timeZone = timeZone
    return style
  }
}
