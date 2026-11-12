/// Where the Calendar tab's marks are being saved, for the status note under the legend.
enum MarksSyncStatus: Equatable {
  /// Kept in memory only; nothing is saved.
  case localOnly
  /// Every change is saved locally, without promising cloud synchronization.
  case savedLocally
  /// Waiting for the first copy of the saved marks.
  case loading
  /// Every change has reached the server.
  case saved
  /// Changes are saved on this phone and will sync when it's back online.
  case savedOnDevice
  /// The marks couldn't be loaded or the last change was rejected.
  case failed
}

/// Adopted by stores that save marks somewhere, so the Calendar tab can show their status.
/// See design.md §5.4.
@MainActor
protocol MarksSyncReporting: AnyObject {
  var syncStatus: MarksSyncStatus { get }
}

/// A failed cloud save can be retried without rebuilding the calendar or losing local edits.
/// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
@MainActor
protocol MarksSyncRetrying: MarksSyncReporting {
  func retrySync()
}
