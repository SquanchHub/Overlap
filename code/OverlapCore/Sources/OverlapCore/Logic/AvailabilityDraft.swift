/// Combines saved availability with local edits that snapshots have not acknowledged.
/// AI assistance: OpenAI Codex; see docs/ai-assistance/2026-11-06-kush-arora-t17-save-order.md.
public struct AvailabilityDraft: Sendable {
  public private(set) var days: [CalendarDate: Set<Int>] = [:]
  private var edits: [CalendarDate: Set<Int>] = [:]

  public init() {}

  public var hasUnacknowledgedEdits: Bool { !edits.isEmpty }

  /// Day patches to replay after a failed save, including an empty set for a cleared day.
  /// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
  public var pendingEdits: [CalendarDate: Set<Int>] { edits }

  public mutating func setMarks(_ minutes: Set<Int>, on day: CalendarDate) {
    edits[day] = minutes
    days[day] = minutes.isEmpty ? nil : minutes
  }

  /// Only a matching, acknowledged snapshot can release a locally edited day.
  public mutating func applySnapshot(
    _ savedDays: [CalendarDate: Set<Int>], hasPendingWrites: Bool
  ) {
    days = savedDays
    for (day, minutes) in edits {
      if !hasPendingWrites && (savedDays[day] ?? []) == minutes {
        edits.removeValue(forKey: day)
      } else {
        days[day] = minutes.isEmpty ? nil : minutes
      }
    }
  }
}
