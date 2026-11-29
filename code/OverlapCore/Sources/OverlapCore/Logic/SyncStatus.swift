// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
/// The status line under the Session screen's grid in My Times mode (T-21). See design.md §2.2.
public enum SyncStatus: Equatable, Sendable {
  /// No availability document yet: "Not confirmed yet".
  case notConfirmed
  /// The draft differs from the confirmed slots: "Unconfirmed changes".
  case unconfirmedChanges
  /// The confirm is in the local cache and not yet on the server: "Saved on this phone…".
  case savedLocally
  /// "Saved".
  case saved

  /// Rules in order; the first match wins.
  public static func derive(
    hasConfirmed: Bool, draft: Set<Int>, confirmed: Set<Int>, hasPendingWrites: Bool
  ) -> SyncStatus {
    if !hasConfirmed { return .notConfirmed }
    if draft != confirmed { return .unconfirmedChanges }
    if hasPendingWrites { return .savedLocally }
    return .saved
  }
}
