import Foundation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
struct FakeSessionService: SessionService {
  let auth: any AuthService
  let database: FakeSessionDatabase
  let connectivity: any ConnectivityMonitor
  var availabilityDatabase: FakeAvailabilityDatabase?
  var codeGenerator: @Sendable () -> String = { SessionCode.generate() }
  /// Whether the second user is in the first one's friends list (T-35). `AppServices.fake`
  /// wires it to `FakePeopleDatabase`; the default treats nobody as a friend.
  /// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
  var isFriend: @Sendable (String, String) -> Bool = { _, _ in false }

  func createSession(name: String, grid: GridSpec) async throws -> Session {
    let uid = try requireOnlineUser()
    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard (1...60).contains(trimmed.count), grid.isValid else { throw SessionError.invalidInput }
    try Task.checkCancellation()
    return try database.create(name: trimmed, grid: grid, userID: uid, codeGenerator: codeGenerator)
  }

  func joinSession(code: String) async throws -> Session {
    let uid = try requireOnlineUser()
    guard let normalized = SessionCode.normalize(code) else { throw SessionError.invalidInput }
    try Task.checkCancellation()
    return try database.join(code: normalized, userID: uid)
  }

  func addParticipant(sessionID: String, userID: String) async throws {
    let uid = try requireOnlineUser()
    guard !userID.isEmpty, userID != uid else { throw SessionError.invalidInput }
    guard isFriend(uid, userID) else { throw SessionError.noAccess }
    try Task.checkCancellation()
    try database.addParticipant(id: sessionID, participantID: userID, hostID: uid)
  }

  func removeSession(id: String, action: SessionRemoval) async throws {
    let uid = try requireOnlineUser()
    try Task.checkCancellation()
    let removed = try database.remove(id: id, action: action, userID: uid)
    availabilityDatabase?.removeUsers(removed, sessionID: id)
  }

  func sessions(for userID: String) -> AsyncThrowingStream<[Session], Error> {
    observe(userID: userID) { records in
      records.filter { $0.participantIds.contains(userID) && $0.grid.isValid }
        .sorted { $0.id < $1.id }
    }
  }

  func session(id: String) -> AsyncThrowingStream<Session, Error> {
    observe(userID: auth.currentUserID) { records in
      guard let session = records.first(where: { $0.id == id }) else {
        throw SessionError.notFound
      }
      guard let uid = auth.currentUserID, session.participantIds.contains(uid) else {
        throw SessionError.noAccess
      }
      guard session.grid.isValid else { throw SessionError.malformedData }
      return session
    }
  }

  func setFinalSlot(
    sessionID: String, slot: Int, onError: @escaping @Sendable @MainActor (Error) -> Void
  ) {
    do {
      guard let uid = auth.currentUserID else { throw SessionError.unauthenticated }
      try database.finalize(id: sessionID, slot: slot, userID: uid)
    } catch {
      Task { @MainActor in onError(error) }
    }
  }

  private func requireOnlineUser() throws -> String {
    guard let uid = auth.currentUserID else { throw SessionError.unauthenticated }
    guard connectivity.isOnline else { throw SessionError.offline }
    return uid
  }

  private func observe<Value: Sendable>(
    userID: String?, transform: @escaping @Sendable ([Session]) throws -> Value
  ) -> AsyncThrowingStream<Value, Error> {
    let (stream, continuation) = AsyncThrowingStream<Value, Error>.makeStream(
      bufferingPolicy: .bufferingNewest(1))
    guard let userID, auth.currentUserID == userID else {
      continuation.finish(throwing: SessionError.unauthenticated)
      return stream
    }
    let box = ListenerBox()
    continuation.onTermination = { _ in box.remove() }
    let remove = database.observe { records in
      guard auth.currentUserID == userID else {
        continuation.finish(throwing: SessionError.unauthenticated)
        return
      }
      do { continuation.yield(try transform(records)) } catch {
        continuation.finish(throwing: error)
      }
    }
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
      remove()
      authTask.cancel()
    }
    return stream
  }
}
