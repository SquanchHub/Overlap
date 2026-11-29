import OverlapCore

/// Calendar state shared by the Firestore adapter and SDK-independent regression tests.
/// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
struct CalendarSyncState {
  private var draft = AvailabilityDraft()
  private var hasLoaded = false
  private var listenerFailed = false
  private var hasPendingWrites = false
  private var revisions: [CalendarDate: Int] = [:]
  private var failedDays: Set<CalendarDate> = []

  var days: [CalendarDate: Set<Int>] { draft.days }
  var pendingEdits: [CalendarDate: Set<Int>] { draft.pendingEdits }

  var status: MarksSyncStatus {
    if listenerFailed || !failedDays.isEmpty { return .failed }
    if !hasLoaded { return .loading }
    if hasPendingWrites || draft.hasUnacknowledgedEdits { return .savedOnDevice }
    return .saved
  }

  /// Returns the revision that the write completion must acknowledge for this day.
  mutating func beginWrite(_ minutes: Set<Int>, on day: CalendarDate) -> Int {
    let revision = (revisions[day] ?? 0) + 1
    revisions[day] = revision
    failedDays.remove(day)
    draft.setMarks(minutes, on: day)
    return revision
  }

  mutating func writeFinished(on day: CalendarDate, revision: Int, failed: Bool) {
    guard revisions[day] == revision else { return }
    if failed {
      failedDays.insert(day)
    } else {
      failedDays.remove(day)
    }
  }

  mutating func receive(
    _ days: [CalendarDate: Set<Int>], hasPendingWrites: Bool, isFromCache: Bool
  ) {
    draft.applySnapshot(days, hasPendingWrites: hasPendingWrites || isFromCache)
    hasLoaded = true
    listenerFailed = false
    self.hasPendingWrites = hasPendingWrites
  }

  mutating func listenerDidFail() {
    listenerFailed = true
  }

  mutating func prepareForRetry() {
    hasLoaded = false
    listenerFailed = false
    hasPendingWrites = false
    failedDays.removeAll()
  }
}
