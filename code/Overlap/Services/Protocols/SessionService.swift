import Foundation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
enum SessionRemoval: Sendable { case delete, leave }

protocol SessionService: Sendable {
  func sessions(for userID: String) -> AsyncThrowingStream<[Session], Error>
  func session(id: String) -> AsyncThrowingStream<Session, Error>
  func createSession(name: String, grid: GridSpec) async throws -> Session
  func joinSession(code: String) async throws -> Session
  /// The host adds one friend as a participant (T-35, AC-20; design.md §4.10). The rules allow
  /// it only for the host and only for people in the host's friends list. Needs a connection.
  /// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
  func addParticipant(sessionID: String, userID: String) async throws
  func removeSession(id: String, action: SessionRemoval) async throws
  func setFinalSlot(
    sessionID: String, slot: Int,
    onError: @escaping @Sendable @MainActor (Error) -> Void)
}

// T-35: a default so test doubles written before T-35 still conform; `FakeSessionService` and
// `FirestoreSessionService` implement it. AI assistance: Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
extension SessionService {
  func removeSession(id: String, action: SessionRemoval) async throws {
    throw SessionError.unavailable
  }

  func addParticipant(sessionID: String, userID: String) async throws {
    throw SessionError.unavailable
  }
}
