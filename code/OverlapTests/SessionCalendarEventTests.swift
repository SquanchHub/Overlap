import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: docs/ai-assistance/2026-11-19-kush-arora-t27-add-to-calendar.md.
struct SessionCalendarEventTests {
  private func session(grid: GridSpec, slot: Int?) -> Session {
    Session(
      id: "event", name: "Planning", code: "ABC234", hostId: "host",
      participantIds: ["host"], grid: grid, createdAt: .now, finalSlot: slot)
  }

  @Test func editorSnapshotUsesTheFinalIntervalAndSessionZone() throws {
    let grid = GridSpec(
      timeZoneID: "Asia/Kolkata", startDate: "2026-11-24",
      dayStartMinute: 540, dayEndMinute: 1080, slotMinutes: 60)
    var item = session(grid: grid, slot: 3)
    let event = try #require(SessionCalendarEvent(session: item))
    #expect(event.title == "Planning")
    #expect(event.startDate == grid.interval(of: 3).start)
    #expect(event.endDate == grid.interval(of: 3).end)
    #expect(event.endDate.timeIntervalSince(event.startDate) == 3600)
    #expect(event.timeZone.identifier == "Asia/Kolkata")
    // A host changing the shared session does not change an editor already open.
    item.finalSlot = 4
    #expect(SessionCalendarEvent(session: item)?.startDate != event.startDate)
  }

  @Test func editorCannotOpenForMissingOrInvalidFinalTimes() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-24")
    for slot in [nil, -1, grid.slotCount] as [Int?] {
      #expect(SessionCalendarEvent(session: session(grid: grid, slot: slot)) == nil)
    }
    let invalid = GridSpec(timeZoneID: "Invalid", startDate: "2026-11-24")
    #expect(SessionCalendarEvent(session: session(grid: invalid, slot: 0)) == nil)
  }
}
