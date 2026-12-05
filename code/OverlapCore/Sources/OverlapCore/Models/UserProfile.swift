import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// A user's public profile, `profiles/{uid}` (T-35, design.md §4.10). It holds only the name
/// other people see; the email stays private in `users/{uid}`.
public struct UserProfile: Codable, Equatable, Hashable, Identifiable, Sendable {
  public var userId: String
  public var displayName: String

  public var id: String { userId }

  public init(userId: String, displayName: String) {
    self.userId = userId
    self.displayName = displayName
  }
}
