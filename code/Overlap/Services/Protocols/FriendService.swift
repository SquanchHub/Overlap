import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// The signed-in user's friends (T-35, AC-19; design.md §4.10). Adding is instant and mutual.
protocol FriendService: Sendable {
  /// Friends with their current names, sorted by name; updates live as friends are added or
  /// removed (on either side).
  func friends(userID: String) -> AsyncThrowingStream<[UserProfile], Error>
  /// Looks up the exact email and adds each user to the other's list. Needs a connection.
  func addFriend(email: String) async throws -> UserProfile
  /// Removes the friendship from both lists. Needs a connection.
  func removeFriend(id: String) async throws
}
