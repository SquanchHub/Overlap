import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// Everyone's confirmed availability in one session, plus whether your own confirm is still
/// waiting to reach the server. See design.md §5.4.
struct AvailabilitySnapshot: Equatable, Sendable {
  var availabilities: [Availability]
  var ownHasPendingWrites: Bool
}

/// Reads and writes `sessions/{sessionId}/availability/{uid}` (T-21). See design.md §4.1 and §5.4.
protocol AvailabilityService: Sendable {
  /// Emits the session's availability documents, then again on every change, including
  /// pending-write changes to your own document.
  func availability(sessionID: String) -> AsyncThrowingStream<AvailabilitySnapshot, Error>

  /// Saves your free slots for the session. Not async: the write goes to the local cache and
  /// syncs later (design.md §4.6). Throws for problems found before writing (signed out, no
  /// backend, invalid input); calls `onError` if the server later rejects the write.
  func confirm(
    sessionID: String, slots: Set<Int>, source: Availability.Source,
    onError: @escaping @Sendable @MainActor (Error) -> Void) throws
}
