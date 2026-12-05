// AI assistance: docs/ai-assistance/2026-11-18-zachary-fitzpatrick-t19-session-models-tests.md.

import Foundation
import Testing
@testable import OverlapCore

/// Tests for Session model initialization, equality, and Codable round-trips (T-19).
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

    // Verify properties match expected initialization values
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

    // Verify optional finalization fields are correctly set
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

    // Verify equality operator behavior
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

    // Encode and decode session to verify Codable conformance
    let data = try encoder.encode(original)
    let decoded = try decoder.decode(Session.self, from: data)

    #expect(decoded == original)
    #expect(decoded.finalSlot == nil)
    #expect(decoded.finalizedAt == nil)
}
