import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

/// The dates on a Home row (design.md §2.2 Home), in the session's time zone:
/// "Nov 23 – Nov 29" and, once the host picks it, the final time (AC-15).
struct HomeRowText {
  let dateRange: String
  /// "Tue, Nov 24 at 9:00 AM" (en_US), or nil when no final time is set.
  let finalTime: String?

  init(session: Session, locale: Locale = .current) {
    let grid = session.grid
    guard grid.isValid else {
      dateRange = ""
      finalTime = nil
      return
    }
    var style = Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian))
    style.timeZone = TimeZone(identifier: grid.timeZoneID) ?? .current
    let first = grid.interval(of: 0).start
    let last = grid.interval(of: grid.slotIndex(day: grid.dayCount - 1, slotOfDay: 0)).start
    let day = style.month(.abbreviated).day()
    dateRange = "\(first.formatted(day)) – \(last.formatted(day))"
    if let slot = session.finalSlot, (0..<grid.slotCount).contains(slot) {
      finalTime = grid.interval(of: slot).start.formatted(
        style.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
    } else {
      finalTime = nil
    }
  }
}
