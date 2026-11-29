import Foundation

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// Drafts in `UserDefaults` under `draft.<uid>.<sessionId>`, as a JSON array of slot indices.
/// Per device and never synced. See design.md §4.6.
final class UserDefaultsDraftStore: DraftStore, @unchecked Sendable {
  // UserDefaults is thread-safe; the class is unchecked only because the SDK type isn't Sendable.
  private let defaults: UserDefaults

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
  }

  static func key(sessionID: String, userID: String) -> String {
    "draft.\(userID).\(sessionID)"
  }

  func load(sessionID: String, userID: String) -> Set<Int>? {
    guard let data = defaults.data(forKey: Self.key(sessionID: sessionID, userID: userID)),
      let slots = try? JSONDecoder().decode([Int].self, from: data)
    else { return nil }
    return Set(slots)
  }

  func save(_ slots: Set<Int>, sessionID: String, userID: String) {
    guard let data = try? JSONEncoder().encode(slots.sorted()) else { return }
    defaults.set(data, forKey: Self.key(sessionID: sessionID, userID: userID))
  }

  func clear(sessionID: String, userID: String) {
    defaults.removeObject(forKey: Self.key(sessionID: sessionID, userID: userID))
  }
}
