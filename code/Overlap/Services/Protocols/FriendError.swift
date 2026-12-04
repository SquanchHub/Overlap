import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// Errors from `ProfileService` and `FriendService` (T-35, design.md §4.10).
enum FriendError: Error, Equatable, Sendable {
  /// The email isn't a valid address.
  case invalidEmail
  /// No Overlap account uses that email (or that account hasn't set a name yet).
  case noAccount
  /// The email is the user's own.
  case isYou
  /// The name is empty or longer than `DisplayName.maxLength`.
  case invalidName
  /// The user hasn't set their own name yet, which friends need to see.
  case needsName
  case offline, unauthenticated, unavailable
}
