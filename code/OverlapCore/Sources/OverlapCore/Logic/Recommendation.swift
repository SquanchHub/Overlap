// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md.
/// One recommended time for a session: a single slot and how many confirmed participants are
/// free in it (T-26, AC-13). See design.md §5.2.
public struct Recommendation: Equatable, Sendable {
  public var slot: Int
  public var freeCount: Int

  public init(slot: Int, freeCount: Int) {
    self.slot = slot
    self.freeCount = freeCount
  }
}
