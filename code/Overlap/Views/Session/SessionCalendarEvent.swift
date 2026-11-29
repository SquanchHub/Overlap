import Foundation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-19-kush-arora-t27-add-to-calendar.md.

/// An immutable snapshot, so a remote final-time change cannot alter an open editor.
struct SessionCalendarEvent: Identifiable {
  let id = UUID()
  let title: String
  let startDate: Date
  let endDate: Date
  let timeZone: TimeZone

  init?(session: Session) {
    guard session.grid.isValid, let slot = session.finalSlot,
      (0..<session.grid.slotCount).contains(slot),
      let zone = TimeZone(identifier: session.grid.timeZoneID)
    else { return nil }
    let interval = session.grid.interval(of: slot)
    title = session.name
    startDate = interval.start
    endDate = interval.end
    timeZone = zone
  }
}
