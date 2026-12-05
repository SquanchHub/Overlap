@preconcurrency import FirebaseFirestore
import Foundation
import OverlapCore

/// Firebase references are thread-safe; stream cancellation removes their listeners from any thread.
/// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-firestore-sessions.md.
final class FirestoreSessionService: SessionService, @unchecked Sendable {
  private let auth: any AuthService
  private let database: Firestore?
  private let connectivity: any ConnectivityMonitor
  private let codeGenerator: @Sendable () -> String
  private static let collisionDomain = "edu.wisc.overlap.session-code-collision"

  init(
    auth: any AuthService, database: Firestore?, connectivity: any ConnectivityMonitor,
    codeGenerator: @escaping @Sendable () -> String = { SessionCode.generate() }
  ) {
    self.auth = auth
    self.database = database
    self.connectivity = connectivity
    self.codeGenerator = codeGenerator
  }

  func createSession(name: String, grid: GridSpec) async throws -> Session {
    let (database, uid) = try onlineContext()
    let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard (1...60).contains(name.count), grid.isValid else { throw SessionError.invalidInput }
    for _ in 0..<5 {
      try Task.checkCancellation()
      let code = codeGenerator()
      guard SessionCode.normalize(code) == code else { throw SessionError.invalidInput }
      let reference = database.collection("sessions").document()
      let codeReference = database.collection("sessionCodes").document(code)
      let session = Session(
        id: reference.documentID, name: name, code: code, hostId: uid,
        participantIds: [uid], grid: grid, createdAt: Date())
      let fields = try Firestore.Encoder().encode(session)
      do {
        try await withCheckedThrowingContinuation {
          (continuation: CheckedContinuation<Void, Error>) in
          database.runTransaction({ transaction, errorPointer in
            do {
              guard !(try transaction.getDocument(codeReference)).exists else {
                errorPointer?.pointee = NSError(domain: Self.collisionDomain, code: 1)
                return nil
              }
              transaction.setData(fields, forDocument: reference)
              transaction.setData(["sessionId": session.id], forDocument: codeReference)
            } catch {
              errorPointer?.pointee = error as NSError
            }
            return nil
          }) { _, error in
            if let error { continuation.resume(throwing: error) } else { continuation.resume() }
          }
        }
        guard auth.currentUserID == uid else { throw SessionError.unauthenticated }
        return session
      } catch {
        if (error as NSError).domain == Self.collisionDomain { continue }
        throw mapped(error)
      }
    }
    throw SessionError.codeGenerationFailed
  }

  func joinSession(code: String) async throws -> Session {
    let (database, uid) = try onlineContext()
    guard let code = SessionCode.normalize(code) else { throw SessionError.invalidInput }
    do {
      try Task.checkCancellation()
      let mapping = try await database.collection("sessionCodes").document(code).getDocument(
        source: .server)
      guard mapping.exists else { throw SessionError.notFound }
      guard let id = mapping.data()?["sessionId"] as? String, Self.validDocumentID(id) else {
        throw SessionError.malformedData
      }
      guard auth.currentUserID == uid else { throw SessionError.unauthenticated }
      let reference = database.collection("sessions").document(id)
      // Non-members cannot read a session. Rules permit only adding the current UID.
      do {
        try await reference.updateData(["participantIds": FieldValue.arrayUnion([uid])])
      } catch {
        if Self.firestoreCode(error) == .permissionDenied { throw SessionError.full }
        throw error
      }
      let snapshot = try await reference.getDocument(source: .server)
      guard auth.currentUserID == uid else { throw SessionError.unauthenticated }
      let joined = try Self.decode(snapshot)
      guard joined.code == code, joined.participantIds.contains(uid) else {
        throw SessionError.malformedData
      }
      return joined
    } catch { throw mapped(error) }
  }

  /// T-35: one `arrayUnion` per friend, so the rules can check that the new uid is the host's
  /// friend. AI assistance: Claude (Claude Opus 5.5); see
  /// docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
  func addParticipant(sessionID: String, userID: String) async throws {
    let (database, uid) = try onlineContext()
    guard Self.validDocumentID(sessionID), Self.validDocumentID(userID), userID != uid else {
      throw SessionError.invalidInput
    }
    do {
      try Task.checkCancellation()
      try await database.collection("sessions").document(sessionID)
        .updateData(["participantIds": FieldValue.arrayUnion([userID])])
    } catch { throw mapped(error) }
  }

  func sessions(for userID: String) -> AsyncThrowingStream<[Session], Error> {
    listen(userID: userID) { database, uid, continuation in
      database.collection("sessions").whereField("participantIds", arrayContains: uid)
        .addSnapshotListener { [self] snapshot, error in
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
          do {
            let sessions = try snapshot.documents.map { try Self.decode($0) }
            guard sessions.allSatisfy({ $0.participantIds.contains(uid) }) else {
              throw SessionError.noAccess
            }
            continuation.yield(sessions)
          } catch { continuation.finish(throwing: error) }
        }
    }
  }

  func session(id: String) -> AsyncThrowingStream<Session, Error> {
    listen(userID: auth.currentUserID) { database, uid, continuation in
      guard Self.validDocumentID(id) else {
        continuation.finish(throwing: SessionError.invalidInput)
        return nil
      }
      return database.collection("sessions").document(id).addSnapshotListener {
        [self] snapshot, error in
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
        // An empty local cache is not proof that the server document is missing.
        if !snapshot.exists && snapshot.metadata.isFromCache { return }
        do {
          let session = try Self.decode(snapshot)
          guard session.participantIds.contains(uid) else { throw SessionError.noAccess }
          continuation.yield(session)
        } catch { continuation.finish(throwing: error) }
      }
    }
  }

  // AI assistance: docs/ai-assistance/2026-12-03-kush-arora-t36-delete-leave-session.md.
  func removeSession(id: String, action: SessionRemoval) async throws {
    let (database, uid) = try onlineContext()
    guard Self.validDocumentID(id) else { throw SessionError.invalidInput }
    let sessionRef = database.collection("sessions").document(id)
    do {
      try await withCheckedThrowingContinuation {
        (continuation: CheckedContinuation<Void, Error>) in
        database.runTransaction({ transaction, errorPointer in
          do {
            guard self.auth.currentUserID == uid else { throw SessionError.unauthenticated }
            let session = try Self.decode(transaction.getDocument(sessionRef))
            let availability = sessionRef.collection("availability")
            switch action {
            case .delete:
              guard session.hostId == uid else { throw SessionError.noAccess }
              guard session.participantIds.allSatisfy(Self.validDocumentID) else {
                throw SessionError.malformedData
              }
              for participant in session.participantIds {
                transaction.deleteDocument(availability.document(participant))
              }
              transaction.deleteDocument(database.collection("sessionCodes").document(session.code))
              transaction.deleteDocument(sessionRef)
            case .leave:
              guard session.hostId != uid, session.participantIds.contains(uid) else {
                throw SessionError.noAccess
              }
              transaction.deleteDocument(availability.document(uid))
              transaction.updateData(
                ["participantIds": FieldValue.arrayRemove([uid])], forDocument: sessionRef)
            }
          } catch {
            errorPointer?.pointee = error as NSError
          }
          return nil
        }) { _, error in
          if let error { continuation.resume(throwing: error) } else { continuation.resume() }
        }
      }
    } catch { throw mapped(error) }
  }

  func setFinalSlot(
    sessionID: String, slot: Int, onError: @escaping @Sendable @MainActor (Error) -> Void
  ) {
    guard auth.currentUserID != nil else {
      Task { @MainActor in onError(SessionError.unauthenticated) }
      return
    }
    guard let database else {
      Task { @MainActor in onError(SessionError.unavailable) }
      return
    }
    guard Self.validDocumentID(sessionID), slot >= 0 else {
      Task { @MainActor in onError(SessionError.invalidInput) }
      return
    }
    // Queues in Firestore's persistent cache while offline; rules check host and slot bounds.
    database.collection("sessions").document(sessionID).updateData([
      "finalSlot": slot, "finalizedAt": FieldValue.serverTimestamp(),
    ]) { [self] error in
      if let error { Task { @MainActor in onError(mapped(error)) } }
    }
  }

  private func onlineContext() throws -> (Firestore, String) {
    guard let database else { throw SessionError.unavailable }
    guard let uid = auth.currentUserID else { throw SessionError.unauthenticated }
    guard connectivity.isOnline else { throw SessionError.offline }
    return (database, uid)
  }

  private func listen<Value: Sendable>(
    userID: String?,
    register: (Firestore, String, AsyncThrowingStream<Value, Error>.Continuation) -> (
      any ListenerRegistration
    )?
  ) -> AsyncThrowingStream<Value, Error> {
    let (stream, continuation) = AsyncThrowingStream<Value, Error>.makeStream(
      bufferingPolicy: .bufferingNewest(1))
    guard let database else {
      continuation.finish(throwing: SessionError.unavailable)
      return stream
    }
    guard let userID, auth.currentUserID == userID else {
      continuation.finish(throwing: SessionError.unauthenticated)
      return stream
    }
    let box = ListenerBox()
    continuation.onTermination = { _ in box.remove() }
    let registration = register(database, userID, continuation).map { FirestoreListenerToken($0) }
    let authTask = Task {
      for await uid in auth.authStateChanges() {
        if Task.isCancelled { break }
        if uid != userID {
          continuation.finish(throwing: SessionError.unauthenticated)
          break
        }
      }
    }
    box.set {
      registration?.remove()
      authTask.cancel()
    }
    return stream
  }

  private static func validDocumentID(_ id: String) -> Bool {
    !id.isEmpty && id != "." && id != ".." && !id.contains("/") && id.utf8.count <= 1500
  }

  private static func decode(_ snapshot: DocumentSnapshot) throws -> Session {
    guard snapshot.exists else { throw SessionError.notFound }
    let session: Session
    do { session = try snapshot.data(as: Session.self) } catch { throw SessionError.malformedData }
    guard session.id == snapshot.documentID, session.grid.isValid,
      (1...60).contains(session.name.count), SessionCode.normalize(session.code) == session.code,
      !session.hostId.isEmpty, session.participantIds.contains(session.hostId),
      session.participantIds.count <= 200,
      Set(session.participantIds).count == session.participantIds.count,
      session.participantIds.allSatisfy({ !$0.isEmpty }),
      session.finalSlot.map({ (0..<session.grid.slotCount).contains($0) }) ?? true
    else { throw SessionError.malformedData }
    return session
  }

  private static func firestoreCode(_ error: Error) -> FirestoreErrorCode.Code? {
    let error = error as NSError
    guard error.domain == FirestoreErrorDomain else { return nil }
    return FirestoreErrorCode.Code(rawValue: error.code)
  }

  private func mapped(_ error: Error) -> Error {
    if error is SessionError || error is CancellationError { return error }
    switch Self.firestoreCode(error) {
    case .unauthenticated: return SessionError.unauthenticated
    case .notFound: return SessionError.notFound
    case .permissionDenied: return SessionError.noAccess
    case .unavailable, .deadlineExceeded:
      return connectivity.isOnline ? SessionError.unavailable : SessionError.offline
    default: return SessionError.unavailable
    }
  }
}
