@preconcurrency import FirebaseFirestore
import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// `ProfileService` on `profiles/{uid}` and `emailIndex/{email}` (T-35, design.md §4.10).
final class FirestoreProfileService: ProfileService, @unchecked Sendable {
  private let auth: any AuthService
  private let database: Firestore?
  private let connectivity: any ConnectivityMonitor

  init(auth: any AuthService, database: Firestore?, connectivity: any ConnectivityMonitor) {
    self.auth = auth
    self.database = database
    self.connectivity = connectivity
  }

  func profile(userID: String) -> AsyncThrowingStream<UserProfile?, Error> {
    FirestorePeopleStream.make(auth: auth, database: database, userID: userID) {
      database, continuation in
      database.collection("profiles").document(userID).addSnapshotListener {
        [connectivity] snapshot, error in
        if let error {
          continuation.finish(throwing: FirestorePeopleStream.mapped(error, connectivity))
          return
        }
        guard let snapshot else { return }
        // An empty cache is not proof that the user has no profile; wait for the server.
        if !snapshot.exists {
          if !snapshot.metadata.isFromCache { continuation.yield(nil) }
          return
        }
        continuation.yield(FirestorePeopleStream.decodeProfile(snapshot, id: userID))
      }
    }
  }

  func setDisplayName(_ name: String) async throws -> UserProfile {
    guard let database else { throw FriendError.unavailable }
    guard let uid = auth.currentUserID else { throw FriendError.unauthenticated }
    guard connectivity.isOnline else { throw FriendError.offline }
    guard let name = DisplayName.normalize(name) else { throw FriendError.invalidName }
    let profile = UserProfile(userId: uid, displayName: name)
    let batch = database.batch()
    batch.setData(
      ["userId": uid, "displayName": name],
      forDocument: database.collection("profiles").document(uid))
    // The rules accept only the signed-in email, lowercased, pointing at this user.
    if let email = auth.currentUserEmail.flatMap({ EmailAddress.normalize($0) }) {
      batch.setData(["userId": uid], forDocument: database.collection("emailIndex").document(email))
    }
    do {
      try Task.checkCancellation()
      try await batch.commit()
    } catch { throw FirestorePeopleStream.mapped(error, connectivity) }
    guard auth.currentUserID == uid else { throw FriendError.unauthenticated }
    return profile
  }
}
