import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// `FriendService` on `FakePeopleDatabase` (T-35, design.md §4.10).
struct FakeFriendService: FriendService {
  let auth: any AuthService
  let database: FakePeopleDatabase
  let connectivity: any ConnectivityMonitor

  func friends(userID: String) -> AsyncThrowingStream<[UserProfile], Error> {
    database.stream(auth: auth, userID: userID) {
      FriendList.sorted(database.friendIDs(of: userID).compactMap { database.profile($0) })
    }
  }

  func addFriend(email: String) async throws -> UserProfile {
    let uid = try requireOnlineUser()
    guard let email = EmailAddress.normalize(email) else { throw FriendError.invalidEmail }
    try Task.checkCancellation()
    guard let friendID = database.userID(forEmail: email) else { throw FriendError.noAccount }
    guard friendID != uid else { throw FriendError.isYou }
    try database.link(uid, friendID)
    guard let profile = database.profile(friendID) else { throw FriendError.noAccount }
    return profile
  }

  func removeFriend(id: String) async throws {
    let uid = try requireOnlineUser()
    database.unlink(uid, id)
  }

  private func requireOnlineUser() throws -> String {
    guard let uid = auth.currentUserID else { throw FriendError.unauthenticated }
    guard connectivity.isOnline else { throw FriendError.offline }
    return uid
  }
}
