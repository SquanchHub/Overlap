// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-05-arsalan-ahmad-t17-availability.md.
/// How much of the compared group is free in one slot.
public enum OverlapLevel: Equatable, Sendable {
  /// Nobody compared is free (or nobody is being compared).
  case none
  /// Some, but not all, of the compared people are free.
  case partial
  /// Everyone compared is free.
  case full
}

/// The combined availability of the compared people for one slot on one day.
public struct SlotOverlap: Equatable, Sendable {
  public var minuteOfDay: Int
  /// The compared people who are free, in the order they were passed to `compare`.
  public var freeUserIDs: [String]
  /// How many people are being compared, including those with no saved record.
  public var totalCount: Int

  public var freeCount: Int { freeUserIDs.count }
  public var level: OverlapLevel {
    AvailabilityComparison.level(freeCount: freeCount, totalCount: totalCount)
  }
}

/// Combines several people's saved free times by matching date and time slot (T-17).
public enum AvailabilityComparison {
  /// `.none` when nobody is free or nobody is compared, `.full` when everyone is free,
  /// otherwise `.partial`.
  public static func level(freeCount: Int, totalCount: Int) -> OverlapLevel {
    if totalCount <= 0 || freeCount <= 0 { return .none }
    return freeCount >= totalCount ? .full : .partial
  }

  /// One result per entry in `minutes`, in the same order.
  ///
  /// - Parameters:
  ///   - userIDs: the people to compare. Duplicates count once. Someone with no entry in
  ///     `records` still counts toward `totalCount` and is treated as not free.
  ///   - records: saved availability by user ID. Records for people not in `userIDs` are ignored.
  public static func compare(
    day: CalendarDate, minutes: [Int], userIDs: [String], records: [String: UserAvailability]
  ) -> [SlotOverlap] {
    let people = unique(userIDs)
    let marks = people.map { records[$0]?.marks(on: day) ?? [] }
    return minutes.map { minute in
      let free = zip(people, marks).filter { $0.1.contains(minute) }.map(\.0)
      return SlotOverlap(minuteOfDay: minute, freeUserIDs: free, totalCount: people.count)
    }
  }

  /// The number of slots in `minutes` on `day` where everyone compared is free.
  public static func fullOverlapCount(
    day: CalendarDate, minutes: [Int], userIDs: [String], records: [String: UserAvailability]
  ) -> Int {
    compare(day: day, minutes: minutes, userIDs: userIDs, records: records)
      .filter { $0.level == .full }.count
  }

  private static func unique(_ ids: [String]) -> [String] {
    var seen = Set<String>()
    return ids.filter { seen.insert($0).inserted }
  }
}
