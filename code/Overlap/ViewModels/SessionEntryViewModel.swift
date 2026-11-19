import Foundation
import Observation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-session-routing.md.
@MainActor
@Observable
final class SessionEntryViewModel {
  private(set) var session: Session?
  private(set) var isLoading = true
  private(set) var isOnline: Bool
  private(set) var errorMessage: String?

  @ObservationIgnored private let services: AppServices
  @ObservationIgnored private let userID: String
  @ObservationIgnored private let sessionID: String
  @ObservationIgnored private var generation = 0

  init(services: AppServices, userID: String, sessionID: String) {
    self.services = services
    self.userID = userID
    self.sessionID = sessionID
    isOnline = services.connectivity.isOnline
  }

  func observeConnectivity() async {
    for await online in services.connectivity.updates() {
      if Task.isCancelled { return }
      isOnline = online
    }
  }

  func load() async {
    generation += 1
    let generation = generation
    session = nil
    errorMessage = nil
    isLoading = true
    guard services.auth.currentUserID == userID else {
      errorMessage = String(localized: "session.entry.failure")
      isLoading = false
      return
    }
    do {
      for try await value in services.sessions.session(id: sessionID) {
        guard !Task.isCancelled, self.generation == generation else { return }
        guard services.auth.currentUserID == userID else { throw SessionError.unauthenticated }
        session = value
        isLoading = false
      }
    } catch {
      guard !Task.isCancelled, self.generation == generation else { return }
      session = nil
      isLoading = false
      errorMessage = String(localized: "session.entry.failure")
    }
  }
}
