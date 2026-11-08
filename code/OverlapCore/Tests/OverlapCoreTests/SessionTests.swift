import Foundation
import Testing
@testable import OverlapCore

@Test func sessionInitialization() {
    let now = Date()
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let session = Session(
        id: "sess_123",
        name: "Team Sync",
        code: "K7MQ2X",
        hostId: "user_abc",
        participantIds: ["user_abc"],
        grid: grid,
        createdAt: now
    )

    #expect(session.id == "sess_123")
    #expect(session.name == "Team Sync")
    #expect(session.code == "K7MQ2X")
    #expect(session.hostId == "user_abc")
    #expect(session.participantIds == ["user_abc"])
    #expect(session.grid == grid)
    #expect(session.createdAt == now)
    #expect(session.finalSlot == nil)
    #expect(session.finalizedAt == nil)
}

@Test func sessionOptionalFinalization() {
    let now = Date()
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let session = Session(
        id: "sess_123",
        name: "Team Sync",
        code: "K7MQ2X",
        hostId: "user_abc",
        participantIds: ["user_abc"],
        grid: grid,
        createdAt: now,
        finalSlot: 14,
        finalizedAt: now
    )

    #expect(session.finalSlot == 14)
    #expect(session.finalizedAt == now)
}

@Test func sessionEquality() {
    let now = Date()
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let session1 = Session(
        id: "sess_123",
        name: "Team Sync",
        code: "K7MQ2X",
        hostId: "user_abc",
        participantIds: ["user_abc"],
        grid: grid,
        createdAt: now
    )
    let session2 = Session(
        id: "sess_123",
        name: "Team Sync",
        code: "K7MQ2X",
        hostId: "user_abc",
        participantIds: ["user_abc"],
        grid: grid,
        createdAt: now
    )
    let session3 = Session(
        id: "sess_123",
        name: "Different Name",
        code: "K7MQ2X",
        hostId: "user_abc",
        participantIds: ["user_abc"],
        grid: grid,
        createdAt: now
    )

    #expect(session1 == session2)
    #expect(session1 != session3)
}

@Test func sessionCodableRoundTrip() throws {
    let now = Date(timeIntervalSince1970: 1700000000)
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let original = Session(
        id: "sess_123",
        name: "Team Sync",
        code: "K7MQ2X",
        hostId: "user_abc",
        participantIds: ["user_abc"],
        grid: grid,
        createdAt: now
    )

    let encoder = JSONEncoder()
    let decoder = JSONDecoder()

    let data = try encoder.encode(original)
    let decoded = try decoder.decode(Session.self, from: data)

    #expect(decoded == original)
    #expect(decoded.finalSlot == nil)
    #expect(decoded.finalizedAt == nil)
}
