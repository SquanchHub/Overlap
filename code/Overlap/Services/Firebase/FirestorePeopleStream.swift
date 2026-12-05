@preconcurrency import FirebaseFirestore
import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// Shared plumbing for the T-35 profile and friends listeners: one stream per signed-in user,
/// finished when they sign out, with Firestore errors mapped to `FriendError`.
enum FirestorePeopleStream {
  static func make<Value: Sendable>(
    auth: any AuthService, database: Firestore?, userID: String,
    register: (Firestore, AsyncThrowingStream<Value, Error>.Continuation) -> (
      any ListenerRegistration
    )
  ) -> AsyncThrowingStream<Value, Error> {
    let (stream, continuation) = AsyncThrowingStream<Value, Error>.makeStream(
      bufferingPolicy: .bufferingNewest(1))
    guard let database else {
      continuation.finish(throwing: FriendError.unavailable)
      return stream
    }
    guard !userID.isEmpty, !userID.contains("/"), auth.currentUserID == userID else {
      continuation.finish(throwing: FriendError.unauthenticated)
      return stream
    }
    let box = ListenerBox()
    continuation.onTermination = { _ in box.remove() }
    let registration = FirestoreListenerToken(register(database, continuation))
    let authTask = Task {
      for await uid in auth.authStateChanges() {
        if Task.isCancelled { break }
        if uid != userID {
          continuation.finish(throwing: FriendError.unauthenticated)
          break
        }
      }
    }
    box.set {
      registration.remove()
      authTask.cancel()
    }
    return stream
  }

  /// A profile, if the document is there and well-formed for `id`.
  static func decodeProfile(_ snapshot: DocumentSnapshot, id: String) -> UserProfile? {
    guard snapshot.exists, let profile = try? snapshot.data(as: UserProfile.self),
      profile.userId == id, DisplayName.normalize(profile.displayName) == profile.displayName
    else { return nil }
    return profile
  }

  static func mapped(_ error: Error, _ connectivity: any ConnectivityMonitor) -> Error {
    if error is FriendError || error is CancellationError { return error }
    let nsError = error as NSError
    guard nsError.domain == FirestoreErrorDomain else { return FriendError.unavailable }
    switch FirestoreErrorCode.Code(rawValue: nsError.code) {
    case .unauthenticated: return FriendError.unauthenticated
    case .unavailable, .deadlineExceeded:
      return connectivity.isOnline ? FriendError.unavailable : FriendError.offline
    default: return FriendError.unavailable
    }
  }
}
