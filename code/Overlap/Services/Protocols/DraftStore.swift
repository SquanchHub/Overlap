import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// Unconfirmed toggles on this device, so they survive a force-quit or going offline (QR-04).
/// See design.md §4.6 and §5.4.
protocol DraftStore: Sendable {
  func load(sessionID: String, userID: String) -> Set<Int>?
  func save(_ slots: Set<Int>, sessionID: String, userID: String)
  func clear(sessionID: String, userID: String)
}
