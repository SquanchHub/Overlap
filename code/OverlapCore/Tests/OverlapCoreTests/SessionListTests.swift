// AI assistance: docs/ai-assistance/2026-11-18-zachary-fitzpatrick-t19-session-models-tests.md.

import Foundation
import Testing
@testable import OverlapCore

@Test func sessionListUpcomingFilteringAndSorting() {
    let grid1 = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let grid2 = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-05")
    let gridPast = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-10-01")

    let t1 = Date(timeIntervalSince1970: 1000)
    let t2 = Date(timeIntervalSince1970: 2000)

    let sPast = Session(id: "past", name: "Past", code: "AAAAAA", hostId: "h1", participantIds: ["h1"], grid: gridPast, createdAt: t1)
    let s1 = Session(id: "s1", name: "S1", code: "BBBBBB", hostId: "h1", participantIds: ["h1"], grid: grid1, createdAt: t2)
    let s2 = Session(id: "s2", name: "S2", code: "CCCCCC", hostId: "h1", participantIds: ["h1"], grid: grid1, createdAt: t1)
    let s3 = Session(id: "s3", name: "S3", code: "DDDDDD", hostId: "h1", participantIds: ["h1"], grid: grid2, createdAt: t1)

    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "America/Chicago")!
    let now = cal.date(from: DateComponents(year: 2026, month: 11, day: 3, hour: 12))!

    // Verify upcoming session filtering removes past sessions and sorts by start date and creation time
    let upcoming = SessionList.upcoming([s1, sPast, s3, s2], now: now)

    #expect(upcoming.map(\.id) == ["s2", "s1", "s3"])
}

@Test func sessionListExactEndBoundary() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let lastDayEnd = grid.lastDayInterval().end
    let session = Session(id: "s1", name: "S1", code: "AAAAAA", hostId: "h1", participantIds: ["h1"], grid: grid, createdAt: Date())

    // Verify exact end boundary filtering behavior
    let removedAtEnd = SessionList.upcoming([session], now: lastDayEnd)
    #expect(removedAtEnd.isEmpty)

    let retainedBeforeEnd = SessionList.upcoming([session], now: lastDayEnd.addingTimeInterval(-1))
    #expect(retainedBeforeEnd.count == 1)
}
