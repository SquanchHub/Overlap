@preconcurrency import FirebaseFirestore
import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// Reads and writes `sessions/{sessionId}/availability/{uid}` in Firestore (T-21).
/// Follows FirestoreSessionService's patterns: streams end on sign-out, and listeners are removed
/// when the stream is cancelled. See design.md §4.4 and §4.6.
final class FirestoreAvailabilityService: AvailabilityService, @unchecked Sendable {
  private let auth: any AuthService
  private let database: Firestore?
  private let connectivity: any ConnectivityMonitor

  init(auth: any AuthService, database: Firestore?, connectivity: any ConnectivityMonitor) {
    self.auth = auth
    self.database = database
    self.connectivity = connectivity
  }

  func availability(sessionID: String) -> AsyncThrowingStream<AvailabilitySnapshot, Error> {
    let (stream, continuation) = AsyncThrowingStream<AvailabilitySnapshot, Error>.makeStream(
      bufferingPolicy: .bufferingNewest(1))
    guard let database else {
      continuation.finish(throwing: SessionError.unavailable)
      return stream
    }
    guard let uid = auth.currentUserID else {
      continuation.finish(throwing: SessionError.unauthenticated)
      return stream
    }
    guard Self.validDocumentID(sessionID) else {
      continuation.finish(throwing: SessionError.invalidInput)
      return stream
    }
    let box = ListenerBox()
    continuation.onTermination = { _ in box.remove() }
    // includeMetadataChanges: hasPendingWrites on your own document drives "Saved on this phone".
    let registration = collection(database, sessionID).addSnapshotListener(
      includeMetadataChanges: true
    ) { [self] snapshot, error in
      guard auth.currentUserID == uid else {
        continuation.finish(throwing: SessionError.unauthenticated)
        return
      }
      if let error {
        continuation.finish(throwing: mapped(error))
        return
      }
      guard let snapshot else {
        continuation.finish(throwing: SessionError.unavailable)
        return
      }
      // An empty cached result isn't proof that nobody has confirmed while the server is
      // reachable; wait for the server. Offline, the cache is all there is.
      if snapshot.isEmpty && snapshot.metadata.isFromCache && connectivity.isOnline { return }
      var records: [Availability] = []
      var ownPending = false
      for document in snapshot.documents {
        // The rules can't check each slot, so skip documents that don't decode rather than
        // failing the whole session; GroupAvailability ignores out-of-range slots.
        guard let record = try? document.data(as: Availability.self),
          record.userId == document.documentID
        else { continue }
        records.append(record)
        if record.userId == uid { ownPending = document.metadata.hasPendingWrites }
      }
      continuation.yield(
        AvailabilitySnapshot(availabilities: records, ownHasPendingWrites: ownPending))
    }
    let token = FirestoreListenerToken(registration)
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
      token.remove()
      authTask.cancel()
    }
    return stream
  }

  func confirm(
    sessionID: String, slots: Set<Int>, source: Availability.Source,
    onError: @escaping @Sendable @MainActor (Error) -> Void
  ) throws {
    guard let database else { throw SessionError.unavailable }
    guard let uid = auth.currentUserID else { throw SessionError.unauthenticated }
    guard Self.validDocumentID(sessionID) else { throw SessionError.invalidInput }
    let free = slots.filter { $0 >= 0 }
    guard free.count <= 1344 else { throw SessionError.invalidInput }
    let record = Availability(userId: uid, freeSlots: free, confirmedAt: Date(), source: source)
    let fields = try Firestore.Encoder().encode(record)
    // Not awaited: the completion runs only once the server answers (design.md §4.6).
    collection(database, sessionID).document(uid).setData(fields) { [self] error in
      guard let error else { return }
      let failure = mapped(error)
      Task { @MainActor in onError(failure) }
    }
  }

  private func collection(_ database: Firestore, _ sessionID: String) -> CollectionReference {
    database.collection("sessions").document(sessionID).collection("availability")
  }

  private static func validDocumentID(_ id: String) -> Bool {
    !id.isEmpty && id != "." && id != ".." && !id.contains("/") && id.utf8.count <= 1500
  }

  // Same mapping as FirestoreSessionService.
  private func mapped(_ error: Error) -> Error {
    if error is SessionError || error is CancellationError { return error }
    let nsError = error as NSError
    guard nsError.domain == FirestoreErrorDomain else { return SessionError.unavailable }
    switch FirestoreErrorCode.Code(rawValue: nsError.code) {
    case .unauthenticated: return SessionError.unauthenticated
    case .notFound: return SessionError.notFound
    case .permissionDenied: return SessionError.noAccess
    case .unavailable, .deadlineExceeded:
      return connectivity.isOnline ? SessionError.unavailable : SessionError.offline
    default: return SessionError.unavailable
    }
  }
}
