import Foundation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
protocol SessionService: Sendable {
  func sessions(for userID: String) -> AsyncThrowingStream<[Session], Error>
  func session(id: String) -> AsyncThrowingStream<Session, Error>
  func createSession(name: String, grid: GridSpec) async throws -> Session
  func joinSession(code: String) async throws -> Session
  func setFinalSlot(
    sessionID: String, slot: Int,
    onError: @escaping @Sendable @MainActor (Error) -> Void)
}
