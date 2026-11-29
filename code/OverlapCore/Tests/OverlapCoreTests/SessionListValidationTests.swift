import Foundation
import Testing

@testable import OverlapCore

// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-main-firebase-consistency.md.
struct SessionListValidationTests {
  @Test(arguments: [
    GridSpec(timeZoneID: "Invalid/Zone", startDate: "2026-11-16"),
    GridSpec(timeZoneID: "America/Chicago", startDate: "2026-02-30"),
    GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-16", slotMinutes: 0),
    GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-16", dayCount: 0),
  ])
  func malformedBackendGridCannotCrashTheUpcomingList(grid: GridSpec) {
    let valid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-16")
    let now = valid.interval(of: 0).start
    let malformed = session("malformed", grid: grid)
    let expected = session("valid", grid: valid)
    #expect(SessionList.upcoming([malformed, expected], now: now).map(\.id) == ["valid"])
  }

  private func session(_ id: String, grid: GridSpec) -> Session {
    Session(
      id: id, name: "Study group", code: "K7MQ2X", hostId: "host",
      participantIds: ["host"], grid: grid, createdAt: Date(timeIntervalSince1970: 0))
  }
}
