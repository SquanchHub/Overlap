// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
import Foundation
import Testing

@testable import OverlapCore

/// T-21: combining confirmed availability in a session. See design.md §5.2 and §5.3.
struct GroupAvailabilityTests {
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-16")
  private let now = Date(timeIntervalSince1970: 1_795_000_000)

  private func record(_ user: String, _ slots: [Int]) -> Availability {
    Availability(userId: user, slots: slots, confirmedAt: now, source: .manual)
  }

  @Test func countsAddUpAcrossParticipants() {
    let group = GroupAvailability.combine(
      [record("a", [0, 1, 2]), record("b", [1, 2]), record("c", [2])],
      participantIds: ["a", "b", "c"], grid: grid)
    #expect(group.counts.count == 196)
    #expect(group.counts[0] == 1)
    #expect(group.counts[1] == 2)
    #expect(group.counts[2] == 3)
    #expect(group.counts[3] == 0)
    #expect(group.counts.reduce(0, +) == 6)
    #expect(group.respondedCount == 3)
    #expect(group.participantCount == 3)
  }

  @Test func outsidersAreIgnored() {
    let group = GroupAvailability.combine(
      [record("a", [5]), record("stranger", [5, 6])], participantIds: ["a", "b"], grid: grid)
    #expect(group.counts[5] == 1)
    #expect(group.counts[6] == 0)
    #expect(group.respondedCount == 1)
    #expect(group.participantCount == 2)
  }

  @Test func outOfRangeIndicesAreIgnored() {
    let group = GroupAvailability.combine(
      [record("a", [-1, 0, 195, 196, 10_000])], participantIds: ["a"], grid: grid)
    #expect(group.counts.count == 196)
    #expect(group.counts[0] == 1)
    #expect(group.counts[195] == 1)
    #expect(group.counts.reduce(0, +) == 2)
  }

  @Test func duplicateIndicesCountOnce() {
    let group = GroupAvailability.combine(
      [record("a", [7, 7, 7])], participantIds: ["a"], grid: grid)
    #expect(group.counts[7] == 1)
  }

  @Test func aSecondDocumentForTheSameUserIsIgnored() {
    let group = GroupAvailability.combine(
      [record("a", [1]), record("a", [2])], participantIds: ["a"], grid: grid)
    #expect(group.counts[1] == 1)
    #expect(group.counts[2] == 0)
    #expect(group.respondedCount == 1)
  }

  @Test func emptySlotsCountAsResponded() {
    let group = GroupAvailability.combine(
      [record("a", []), record("b", [3])], participantIds: ["a", "b", "c"], grid: grid)
    #expect(group.respondedCount == 2)
    #expect(group.participantCount == 3)
    #expect(group.counts[3] == 1)
  }

  @Test func respondedVersusParticipantCounts() {
    let none = GroupAvailability.combine([], participantIds: ["a", "b"], grid: grid)
    #expect(none.respondedCount == 0)
    #expect(none.participantCount == 2)
    #expect(none.counts.allSatisfy { $0 == 0 })

    let duplicatedIDs = GroupAvailability.combine(
      [record("a", [0])], participantIds: ["a", "a", "b"], grid: grid)
    #expect(duplicatedIDs.participantCount == 2)
  }

  @Test func invalidGridGivesNoCounts() {
    let broken = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-16", slotMinutes: 0)
    let group = GroupAvailability.combine([record("a", [0])], participantIds: ["a"], grid: broken)
    #expect(group.counts.isEmpty)
    #expect(group.respondedCount == 1)
  }

  @Test func confirmInitializerSortsAndDeduplicates() {
    let availability = Availability(
      userId: "a", freeSlots: [9, 2, 5], confirmedAt: now, source: .calendar)
    #expect(availability.slots == [2, 5, 9])
    #expect(availability.source == .calendar)
  }

  @Test func availabilityRoundTripsThroughCodable() throws {
    let original = record("a", [1, 4])
    let data = try JSONEncoder().encode(original)
    #expect(try JSONDecoder().decode(Availability.self, from: data) == original)
    let json = try #require(String(data: data, encoding: .utf8))
    #expect(json.contains("\"source\":\"manual\""))
  }
}
