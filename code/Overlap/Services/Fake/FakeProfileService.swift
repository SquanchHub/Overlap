import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// `ProfileService` on `FakePeopleDatabase` (T-35, design.md §4.10).
struct FakeProfileService: ProfileService {
  let auth: any AuthService
  let database: FakePeopleDatabase
  let connectivity: any ConnectivityMonitor

  func profile(userID: String) -> AsyncThrowingStream<UserProfile?, Error> {
    database.stream(auth: auth, userID: userID) { database.profile(userID) }
  }

  func setDisplayName(_ name: String) async throws -> UserProfile {
    guard let uid = auth.currentUserID else { throw FriendError.unauthenticated }
    guard connectivity.isOnline else { throw FriendError.offline }
    guard let name = DisplayName.normalize(name) else { throw FriendError.invalidName }
    try Task.checkCancellation()
    let profile = UserProfile(userId: uid, displayName: name)
    database.setProfile(
      profile, email: auth.currentUserEmail.flatMap { EmailAddress.normalize($0) })
    return profile
  }
}
