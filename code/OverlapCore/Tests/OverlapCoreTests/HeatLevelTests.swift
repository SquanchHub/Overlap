// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
import Testing

@testable import OverlapCore

/// T-21: Group-mode shading buckets. See design.md §5.2.
struct HeatLevelTests {
  @Test func zeroCountOrNoParticipantsIsLevelZero() {
    #expect(HeatLevel.level(count: 0, participantCount: 5) == 0)
    #expect(HeatLevel.level(count: 0, participantCount: 0) == 0)
    #expect(HeatLevel.level(count: 3, participantCount: 0) == 0)
    #expect(HeatLevel.level(count: -1, participantCount: 4) == 0)
  }

  @Test func bucketBoundariesWithFourParticipants() {
    #expect(HeatLevel.level(count: 1, participantCount: 4) == 1)  // 25%
    #expect(HeatLevel.level(count: 2, participantCount: 4) == 2)  // 50%
    #expect(HeatLevel.level(count: 3, participantCount: 4) == 3)  // 75%
    #expect(HeatLevel.level(count: 4, participantCount: 4) == 4)  // 100%
  }

  @Test func justAboveEachBoundaryMovesUp() {
    // 26%, 51%, 76% of 100 participants.
    #expect(HeatLevel.level(count: 25, participantCount: 100) == 1)
    #expect(HeatLevel.level(count: 26, participantCount: 100) == 2)
    #expect(HeatLevel.level(count: 50, participantCount: 100) == 2)
    #expect(HeatLevel.level(count: 51, participantCount: 100) == 3)
    #expect(HeatLevel.level(count: 75, participantCount: 100) == 3)
    #expect(HeatLevel.level(count: 76, participantCount: 100) == 4)
  }

  @Test func smallGroups() {
    #expect(HeatLevel.level(count: 1, participantCount: 1) == 4)
    #expect(HeatLevel.level(count: 1, participantCount: 3) == 2)  // 33%
    #expect(HeatLevel.level(count: 2, participantCount: 3) == 3)  // 67%
    #expect(HeatLevel.level(count: 3, participantCount: 5) == 3)  // 60%
  }

  @Test func countAboveParticipantsIsCapped() {
    #expect(HeatLevel.level(count: 9, participantCount: 4) == 4)
  }
}
