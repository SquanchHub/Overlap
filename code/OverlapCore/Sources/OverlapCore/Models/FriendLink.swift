import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// One entry in a user's friends list, `users/{uid}/friends/{friendId}` (T-35, design.md §4.10).
/// The friend's name is read from their profile, so a rename shows up everywhere.
public struct FriendLink: Codable, Equatable, Sendable {
  public var friendId: String
  public var addedAt: Date

  public init(friendId: String, addedAt: Date) {
    self.friendId = friendId
    self.addedAt = addedAt
  }
}
