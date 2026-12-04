import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// The signed-in user's display name (T-35, AC-18; design.md §4.10).
protocol ProfileService: Sendable {
  /// The user's profile, live; `nil` until they set a name.
  func profile(userID: String) -> AsyncThrowingStream<UserProfile?, Error>
  /// Saves the name to `profiles/{uid}` and the user's email to `emailIndex`, so friends can
  /// find them. Needs a connection.
  func setDisplayName(_ name: String) async throws -> UserProfile
}
