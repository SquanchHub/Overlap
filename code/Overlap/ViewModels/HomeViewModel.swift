import Foundation
import Observation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

/// Home's Upcoming Events and the Sessions tab (T-22, design.md §2.2 and §3): the signed-in
/// user's sessions from `SessionService`, filtered and sorted by `SessionList.upcoming`.
/// Firestore's persistent cache serves the list after a relaunch, even offline (AC-12).
@MainActor
@Observable
final class HomeViewModel {
  private(set) var sessions: [Session] = []
  /// True until the first list arrives or the list fails.
  private(set) var isLoading = true
  private(set) var isOnline: Bool
  private(set) var errorMessage: String?

  let currentUserID: String

  @ObservationIgnored private let services: AppServices
  @ObservationIgnored private let now: () -> Date

  /// Stores only its arguments; listening starts in `start()` (design.md §1).
  init(userID: String, services: AppServices, now: @escaping () -> Date = Date.init) {
    currentUserID = userID
    self.services = services
    self.now = now
    isOnline = services.connectivity.isOnline
  }

  /// Listens to the session list and connectivity until the view's task ends.
  func start() async {
    await withTaskGroup(of: Void.self) { tasks in
      tasks.addTask { await self.listenToSessions() }
      tasks.addTask { await self.listenToConnectivity() }
    }
  }

  private func listenToSessions() async {
    do {
      for try await value in services.sessions.sessions(for: currentUserID) {
        sessions = SessionList.upcoming(value, now: now())
        errorMessage = nil
        isLoading = false
      }
    } catch {
      if error is CancellationError { return }
      errorMessage = String(localized: "home.error.loadFailed")
      isLoading = false
    }
  }

  private func listenToConnectivity() async {
    for await online in services.connectivity.updates() {
      isOnline = online
    }
  }
}
