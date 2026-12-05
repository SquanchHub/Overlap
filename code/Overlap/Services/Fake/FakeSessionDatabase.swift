import Foundation
import OverlapCore

/// Shared by injected fake clients, just as real clients share a Firestore database.
/// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
final class FakeSessionDatabase: @unchecked Sendable {
  // A stream may remove its listener synchronously when yield/finish terminates it.
  private let lock = NSRecursiveLock()
  private var records: [String: Session]
  private var listeners: [UUID: @Sendable ([Session]) -> Void] = [:]

  init(sessions: [Session] = []) {
    records = Dictionary(sessions.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
  }

  var listenerCount: Int { lock.withLock { listeners.count } }

  /// The current record, for fake services that check membership (T-21).
  /// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.
  func session(id: String) -> Session? { lock.withLock { records[id] } }

  func observe(_ listener: @escaping @Sendable ([Session]) -> Void) -> @Sendable () -> Void {
    let id = UUID()
    lock.withLock {
      listeners[id] = listener
      listener(Array(records.values))
    }
    return { [weak self] in
      _ = self?.lock.withLock { self?.listeners.removeValue(forKey: id) }
    }
  }

  func create(
    name: String, grid: GridSpec, userID: String, codeGenerator: @Sendable () -> String
  ) throws -> Session {
    try lock.withLock {
      for _ in 0..<5 {
        let code = codeGenerator()
        guard SessionCode.normalize(code) == code else { throw SessionError.invalidInput }
        guard !records.values.contains(where: { $0.code == code }) else { continue }
        let session = Session(
          id: UUID().uuidString, name: name, code: code, hostId: userID,
          participantIds: [userID], grid: grid, createdAt: Date())
        records[session.id] = session
        publish()
        return session
      }
      throw SessionError.codeGenerationFailed
    }
  }

  func join(code: String, userID: String) throws -> Session {
    try lock.withLock {
      guard var session = records.values.first(where: { $0.code == code }) else {
        throw SessionError.notFound
      }
      guard session.grid.isValid else { throw SessionError.malformedData }
      if session.participantIds.contains(userID) { return session }
      guard session.participantIds.count < 200 else { throw SessionError.full }
      session.participantIds.append(userID)
      records[session.id] = session
      publish()
      return session
    }
  }

  /// The host adds one friend (T-35). The caller checks the friendship, as the rules do.
  /// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
  func addParticipant(id: String, participantID: String, hostID: String) throws {
    try lock.withLock {
      guard var session = records[id] else { throw SessionError.notFound }
      guard session.hostId == hostID else { throw SessionError.noAccess }
      if session.participantIds.contains(participantID) { return }
      guard session.participantIds.count < 200 else { throw SessionError.full }
      session.participantIds.append(participantID)
      records[id] = session
      publish()
    }
  }

  func remove(id: String, action: SessionRemoval, userID: String) throws -> [String] {
    try lock.withLock {
      guard var session = records[id] else { throw SessionError.notFound }
      let removedUsers: [String]
      switch action {
      case .delete:
        guard session.hostId == userID else { throw SessionError.noAccess }
        removedUsers = session.participantIds
        records[id] = nil
      case .leave:
        guard session.hostId != userID, session.participantIds.contains(userID) else {
          throw SessionError.noAccess
        }
        session.participantIds.removeAll { $0 == userID }
        removedUsers = [userID]
        records[id] = session
      }
      publish()
      return removedUsers
    }
  }

  func finalize(id: String, slot: Int, userID: String) throws {
    try lock.withLock {
      guard var session = records[id] else { throw SessionError.notFound }
      guard session.hostId == userID else { throw SessionError.noAccess }
      guard session.grid.isValid, (0..<session.grid.slotCount).contains(slot) else {
        throw SessionError.invalidInput
      }
      session.finalSlot = slot
      session.finalizedAt = Date()
      records[id] = session
      publish()
    }
  }

  // Called only under lock; AsyncStream.yield schedules consumers without awaiting them.
  private func publish() {
    let snapshot = Array(records.values)
    for listener in Array(listeners.values) { listener(snapshot) }
  }
}
