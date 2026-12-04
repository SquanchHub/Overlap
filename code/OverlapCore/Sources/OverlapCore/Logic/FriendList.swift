import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// How friends are listed on the Friends tab and Start Session (T-35, design.md §4.10).
public enum FriendList {
  /// One entry per user, sorted by name (ignoring case), then by user ID so equal names keep a
  /// stable order.
  public static func sorted(_ profiles: [UserProfile]) -> [UserProfile] {
    var seen = Set<String>()
    return profiles.filter { seen.insert($0.userId).inserted }
      .sorted { lhs, rhs in
        let left = lhs.displayName.lowercased()
        let right = rhs.displayName.lowercased()
        return left != right ? left < right : lhs.userId < rhs.userId
      }
  }
}
