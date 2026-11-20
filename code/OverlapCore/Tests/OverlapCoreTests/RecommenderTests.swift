// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md.
import Foundation
import Testing

@testable import OverlapCore

/// T-26: recommended times (AC-13). See design.md §5.2 and the Recommender row of §5.3.
struct RecommenderTests {
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-16")
  /// Before the grid starts, so no slot is past unless a test says so.
  private var beforeGrid: Date { grid.interval(of: 0).start.addingTimeInterval(-3600) }

  /// A group where `free[slot]` participants are free in `slot` and every other slot is empty.
  private func group(_ free: [Int: Int], responded: Int = 3) -> GroupAvailability {
    var counts = Array(repeating: 0, count: grid.slotCount)
    for (slot, count) in free { counts[slot] = count }
    return GroupAvailability(counts: counts, respondedCount: responded, participantCount: 5)
  }

  @Test func fewerThanTwoRespondedGivesNothing() {
    let free = [4: 1, 9: 1]
    #expect(Recommender.recommend(group(free, responded: 0), grid: grid, now: beforeGrid).isEmpty)
    #expect(Recommender.recommend(group(free, responded: 1), grid: grid, now: beforeGrid).isEmpty)
    #expect(
      Recommender.recommend(group(free, responded: 2), grid: grid, now: beforeGrid).count == 2)
  }

  @Test func mostFreeComesFirstAndTiesGoToTheEarlierSlot() {
    let result = Recommender.recommend(
      group([40: 2, 7: 3, 12: 2, 100: 1, 3: 2]), grid: grid, now: beforeGrid)
    #expect(
      result == [
        Recommendation(slot: 7, freeCount: 3),
        Recommendation(slot: 3, freeCount: 2),
        Recommendation(slot: 12, freeCount: 2),
      ])
  }

  @Test func slotsNobodyIsFreeInAreSkipped() {
    let result = Recommender.recommend(group([5: 2]), grid: grid, now: beforeGrid)
    #expect(result == [Recommendation(slot: 5, freeCount: 2)])
    #expect(Recommender.recommend(group([:]), grid: grid, now: beforeGrid).isEmpty)
  }

  @Test func pastAndStartedSlotsAreSkipped() {
    let free = [2: 4, 10: 4, 11: 4, 30: 1]
    // Slot 10 starts exactly now, so it has started; slot 2 is over.
    let atSlot10 = grid.interval(of: 10).start
    #expect(
      Recommender.recommend(group(free), grid: grid, now: atSlot10)
        == [Recommendation(slot: 11, freeCount: 4), Recommendation(slot: 30, freeCount: 1)])
    // Halfway through slot 11, it has started too.
    let duringSlot11 = grid.interval(of: 11).start.addingTimeInterval(15 * 60)
    #expect(
      Recommender.recommend(group(free), grid: grid, now: duringSlot11)
        == [Recommendation(slot: 30, freeCount: 1)])
    // After the grid ends, nothing is upcoming.
    let afterGrid = grid.interval(of: grid.slotCount - 1).end
    #expect(Recommender.recommend(group(free), grid: grid, now: afterGrid).isEmpty)
  }

  @Test func atMostThreeByDefaultOrTheGivenLimit() {
    let free = Dictionary(uniqueKeysWithValues: (0..<10).map { ($0, 2) })
    #expect(
      Recommender.recommend(group(free), grid: grid, now: beforeGrid).map(\.slot) == [0, 1, 2])
    #expect(
      Recommender.recommend(group(free), grid: grid, now: beforeGrid, limit: 5).map(\.slot)
        == [0, 1, 2, 3, 4])
    #expect(Recommender.recommend(group(free), grid: grid, now: beforeGrid, limit: 0).isEmpty)
  }

  @Test func invalidGridsOrMismatchedCountsGiveNothing() {
    var invalid = grid
    invalid.slotMinutes = 0
    #expect(Recommender.recommend(group([1: 2]), grid: invalid, now: beforeGrid).isEmpty)
    let short = GroupAvailability(counts: [2, 2], respondedCount: 2, participantCount: 2)
    #expect(Recommender.recommend(short, grid: grid, now: beforeGrid).isEmpty)
  }

  @Test func worksWithCountsFromCombine() {
    let now = beforeGrid
    let records = [
      Availability(userId: "a", slots: [20, 21, 22], confirmedAt: now, source: .manual),
      Availability(userId: "b", slots: [21, 22], confirmedAt: now, source: .manual),
      Availability(userId: "c", slots: [22], confirmedAt: now, source: .calendar),
    ]
    let combined = GroupAvailability.combine(records, participantIds: ["a", "b", "c"], grid: grid)
    #expect(
      Recommender.recommend(combined, grid: grid, now: now)
        == [
          Recommendation(slot: 22, freeCount: 3),
          Recommendation(slot: 21, freeCount: 2),
          Recommendation(slot: 20, freeCount: 1),
        ])
  }
}
