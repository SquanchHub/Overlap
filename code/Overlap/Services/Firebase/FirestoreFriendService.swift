@preconcurrency import FirebaseFirestore
import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// `FriendService` on `users/{uid}/friends` and `profiles` (T-35, design.md §4.10).
final class FirestoreFriendService: FriendService, @unchecked Sendable {
  private let auth: any AuthService
  private let database: Firestore?
  private let connectivity: any ConnectivityMonitor

  init(auth: any AuthService, database: Firestore?, connectivity: any ConnectivityMonitor) {
    self.auth = auth
    self.database = database
    self.connectivity = connectivity
  }

  func friends(userID: String) -> AsyncThrowingStream<[UserProfile], Error> {
    FirestorePeopleStream.make(auth: auth, database: database, userID: userID) {
      database, continuation in
      // Names live in each friend's profile, so a snapshot of IDs is followed by profile reads.
      // `generation` drops results from an older snapshot that finish after a newer one.
      let generation = FriendGeneration()
      return database.collection("users").document(userID).collection("friends")
        .addSnapshotListener { [connectivity] snapshot, error in
          if let error {
            continuation.finish(throwing: FirestorePeopleStream.mapped(error, connectivity))
            return
          }
          guard let snapshot else { return }
          let ids = snapshot.documents.map(\.documentID).filter { $0 != userID }
          let current = generation.next()
          let shared = SharedFirestore(database)
          Task {
            let profiles = await Self.profiles(ids, in: shared)
            if generation.isCurrent(current) { continuation.yield(FriendList.sorted(profiles)) }
          }
        }
    }
  }

  func addFriend(email: String) async throws -> UserProfile {
    let (database, uid) = try onlineContext()
    guard let email = EmailAddress.normalize(email) else { throw FriendError.invalidEmail }
    do {
      try Task.checkCancellation()
      let entry = try await database.collection("emailIndex").document(email)
        .getDocument(source: .server)
      guard let friendID = entry.data()?["userId"] as? String, !friendID.isEmpty,
        !friendID.contains("/")
      else { throw FriendError.noAccount }
      guard friendID != uid else { throw FriendError.isYou }
      let mine = try await database.collection("profiles").document(uid).getDocument()
      guard mine.exists else { throw FriendError.needsName }
      let theirs = try await database.collection("profiles").document(friendID)
        .getDocument(source: .server)
      guard let profile = FirestorePeopleStream.decodeProfile(theirs, id: friendID) else {
        throw FriendError.noAccount
      }
      let batch = database.batch()
      batch.setData(
        ["friendId": friendID, "addedAt": FieldValue.serverTimestamp()],
        forDocument: Self.link(uid, friendID, in: database))
      batch.setData(
        ["friendId": uid, "addedAt": FieldValue.serverTimestamp()],
        forDocument: Self.link(friendID, uid, in: database))
      try await batch.commit()
      guard auth.currentUserID == uid else { throw FriendError.unauthenticated }
      return profile
    } catch { throw FirestorePeopleStream.mapped(error, connectivity) }
  }

  func removeFriend(id: String) async throws {
    let (database, uid) = try onlineContext()
    guard !id.isEmpty, !id.contains("/"), id != uid else { throw FriendError.noAccount }
    let batch = database.batch()
    batch.deleteDocument(Self.link(uid, id, in: database))
    batch.deleteDocument(Self.link(id, uid, in: database))
    do { try await batch.commit() } catch {
      throw FirestorePeopleStream.mapped(error, connectivity)
    }
  }

  private func onlineContext() throws -> (Firestore, String) {
    guard let database else { throw FriendError.unavailable }
    guard let uid = auth.currentUserID else { throw FriendError.unauthenticated }
    guard connectivity.isOnline else { throw FriendError.offline }
    return (database, uid)
  }

  private static func link(_ owner: String, _ friend: String, in database: Firestore)
    -> DocumentReference
  {
    database.collection("users").document(owner).collection("friends").document(friend)
  }

  /// Reads each friend's profile in parallel; a friend without a readable profile is skipped.
  private static func profiles(_ ids: [String], in shared: SharedFirestore) async -> [UserProfile] {
    await withTaskGroup(of: UserProfile?.self) { group in
      for id in ids {
        group.addTask {
          guard
            let snapshot = try? await shared.database.collection("profiles").document(id)
              .getDocument()
          else { return nil }
          return FirestorePeopleStream.decodeProfile(snapshot, id: id)
        }
      }
      var result: [UserProfile] = []
      for await profile in group { if let profile { result.append(profile) } }
      return result
    }
  }
}

/// Firestore is thread-safe (see the note on `FirestoreSessionService`), but the SDK doesn't
/// mark it `Sendable`; this lets profile reads run in child tasks.
private struct SharedFirestore: @unchecked Sendable {
  let database: Firestore
  init(_ database: Firestore) { self.database = database }
}

/// A counter shared by one friends listener, so only the newest snapshot's names are shown.
private final class FriendGeneration: @unchecked Sendable {
  private let lock = NSLock()
  private var value = 0
  func next() -> Int {
    lock.withLock {
      value += 1
      return value
    }
  }
  func isCurrent(_ generation: Int) -> Bool { lock.withLock { value == generation } }
}
