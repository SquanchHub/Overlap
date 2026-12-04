import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// User-facing text for `FriendError` (T-35, design.md §4.10), shared by the name and friends
/// screens.
enum FriendMessages {
  static func text(for error: Error) -> String {
    switch error as? FriendError {
    case .invalidEmail: String(localized: "friends.error.invalidEmail")
    case .noAccount: String(localized: "friends.error.noAccount")
    case .isYou: String(localized: "friends.error.isYou")
    case .invalidName: String(localized: "name.error.invalid")
    case .needsName: String(localized: "friends.error.needsName")
    case .offline: String(localized: "friends.error.offline")
    case .unauthenticated: String(localized: "friends.error.signedOut")
    case .unavailable, nil: String(localized: "friends.error.failed")
    }
  }
}
