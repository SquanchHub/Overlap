import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// The default for `AppServices.profiles` and `.friends` when a caller builds `AppServices`
/// by hand without them (T-35). Profiles and friends report `unavailable`, so the name prompt
/// never blocks such a caller.
struct UnavailablePeopleService: ProfileService, FriendService {
  func profile(userID: String) -> AsyncThrowingStream<UserProfile?, Error> {
    AsyncThrowingStream { $0.finish(throwing: FriendError.unavailable) }
  }
  func setDisplayName(_ name: String) async throws -> UserProfile {
    throw FriendError.unavailable
  }
  func friends(userID: String) -> AsyncThrowingStream<[UserProfile], Error> {
    AsyncThrowingStream { $0.finish(throwing: FriendError.unavailable) }
  }
  func addFriend(email: String) async throws -> UserProfile { throw FriendError.unavailable }
  func removeFriend(id: String) async throws { throw FriendError.unavailable }
}
