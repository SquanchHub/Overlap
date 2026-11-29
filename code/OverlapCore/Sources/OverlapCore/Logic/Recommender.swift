import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md.
/// Ranks a session's slots by how many confirmed participants are free (T-26, AC-13).
/// See design.md §5.2.
public enum Recommender {
  /// The best upcoming slots, most free participants first.
  ///
  /// - Returns `[]` until at least two participants have confirmed.
  /// - Skips slots nobody is free in, and slots that have already started (a slot starting
  ///   exactly at `now` counts as started, like the Session screen's dimmed cells).
  /// - Ties go to the earlier slot.
  /// - Returns at most `limit` results; each one is a single slot (`grid.slotMinutes` long).
  public static func recommend(
    _ group: GroupAvailability, grid: GridSpec, now: Date, limit: Int = 3
  ) -> [Recommendation] {
    guard group.respondedCount >= 2, limit > 0, grid.isValid,
      group.counts.count == grid.slotCount
    else { return [] }
    let ranked = group.counts.indices
      .filter { group.counts[$0] > 0 }
      .sorted { lhs, rhs in
        group.counts[lhs] != group.counts[rhs]
          ? group.counts[lhs] > group.counts[rhs] : lhs < rhs
      }
    // Date math is the expensive part, so only the best-ranked slots are checked against `now`.
    var result: [Recommendation] = []
    for slot in ranked where grid.interval(of: slot).start > now {
      result.append(Recommendation(slot: slot, freeCount: group.counts[slot]))
      if result.count == limit { break }
    }
    return result
  }
}
