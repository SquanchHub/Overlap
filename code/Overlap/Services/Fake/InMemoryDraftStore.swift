import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// Drafts kept in memory, for fake mode and tests.
final class InMemoryDraftStore: DraftStore, @unchecked Sendable {
  private let lock = NSLock()
  private var drafts: [String: Set<Int>] = [:]

  func load(sessionID: String, userID: String) -> Set<Int>? {
    lock.withLock { drafts[UserDefaultsDraftStore.key(sessionID: sessionID, userID: userID)] }
  }

  func save(_ slots: Set<Int>, sessionID: String, userID: String) {
    lock.withLock {
      drafts[UserDefaultsDraftStore.key(sessionID: sessionID, userID: userID)] = slots
    }
  }

  func clear(sessionID: String, userID: String) {
    _ = lock.withLock {
      drafts.removeValue(forKey: UserDefaultsDraftStore.key(sessionID: sessionID, userID: userID))
    }
  }
}
