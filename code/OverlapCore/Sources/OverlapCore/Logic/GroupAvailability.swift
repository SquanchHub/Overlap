// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
/// How many confirmed participants are free in each slot of a session (T-21, AC-10).
/// See design.md §5.2.
public struct GroupAvailability: Equatable, Sendable {
  /// `counts.count == grid.slotCount`; `counts[i]` is the number of confirmed participants free
  /// in slot `i`. Empty when the grid is invalid.
  public var counts: [Int]
  /// Participants with an `Availability` document.
  public var respondedCount: Int
  /// `participantIds.count`, without duplicates.
  public var participantCount: Int

  public init(counts: [Int], respondedCount: Int, participantCount: Int) {
    self.counts = counts
    self.respondedCount = respondedCount
    self.participantCount = participantCount
  }

  /// Combines every participant's confirmed slots.
  ///
  /// - Availability from users not in `participantIds` is ignored.
  /// - Slot indices outside `0 ..< grid.slotCount` are ignored.
  /// - A duplicated index counts once; a second document for the same user is ignored.
  /// - An empty `slots` array counts as responded, with zero free slots.
  public static func combine(
    _ availabilities: [Availability], participantIds: [String], grid: GridSpec
  ) -> GroupAvailability {
    let participants = Set(participantIds)
    let slotCount = grid.isValid ? grid.slotCount : 0
    var counts = Array(repeating: 0, count: slotCount)
    var responded = Set<String>()
    for availability in availabilities
    where participants.contains(availability.userId) && !responded.contains(availability.userId) {
      responded.insert(availability.userId)
      for slot in Set(availability.slots) where (0..<slotCount).contains(slot) {
        counts[slot] += 1
      }
    }
    return GroupAvailability(
      counts: counts, respondedCount: responded.count, participantCount: participants.count)
  }
}
