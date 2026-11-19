import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// In-memory `AvailabilityService` that enforces the same rules as Firestore: only participants
/// can read, and only your own document can be written (design.md §4.2).
struct FakeAvailabilityService: AvailabilityService {
  let auth: any AuthService
  let sessions: FakeSessionDatabase
  let database: FakeAvailabilityDatabase
  let connectivity: any ConnectivityMonitor

  func availability(sessionID: String) -> AsyncThrowingStream<AvailabilitySnapshot, Error> {
    let (stream, continuation) = AsyncThrowingStream<AvailabilitySnapshot, Error>.makeStream(
      bufferingPolicy: .bufferingNewest(1))
    guard let uid = auth.currentUserID else {
      continuation.finish(throwing: SessionError.unauthenticated)
      return stream
    }
    guard let session = sessions.session(id: sessionID) else {
      continuation.finish(throwing: SessionError.notFound)
      return stream
    }
    guard session.participantIds.contains(uid) else {
      continuation.finish(throwing: SessionError.noAccess)
      return stream
    }
    let box = ListenerBox()
    continuation.onTermination = { _ in box.remove() }
    let remove = database.observe(sessionID: sessionID) { records, pendingUsers in
      guard auth.currentUserID == uid else {
        continuation.finish(throwing: SessionError.unauthenticated)
        return
      }
      continuation.yield(
        AvailabilitySnapshot(
          availabilities: records, ownHasPendingWrites: pendingUsers.contains(uid)))
    }
    let authTask = Task {
      for await current in auth.authStateChanges() {
        if Task.isCancelled { break }
        if current != uid {
          continuation.finish(throwing: SessionError.unauthenticated)
          break
        }
      }
    }
    box.set {
      remove()
      authTask.cancel()
    }
    return stream
  }

  func confirm(
    sessionID: String, slots: Set<Int>, source: Availability.Source,
    onError: @escaping @Sendable @MainActor (Error) -> Void
  ) throws {
    guard let uid = auth.currentUserID else { throw SessionError.unauthenticated }
    let free = slots.filter { $0 >= 0 }
    guard free.count <= 1344 else { throw SessionError.invalidInput }
    // Like the server rules, membership is checked when the write arrives, not before.
    guard let session = sessions.session(id: sessionID), session.participantIds.contains(uid) else {
      Task { @MainActor in onError(SessionError.noAccess) }
      return
    }
    database.write(
      Availability(userId: uid, freeSlots: free, confirmedAt: Date(), source: source),
      sessionID: sessionID, pending: !connectivity.isOnline)
  }
}
