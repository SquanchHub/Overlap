import Foundation
import Observation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-join-session.md.
@MainActor
@Observable
final class JoinSessionViewModel {
  var code: String
  private(set) var isLoading = false
  private(set) var isOnline: Bool
  private(set) var errorMessage: String?
  private(set) var joinedSession: Session?

  @ObservationIgnored private let services: AppServices
  @ObservationIgnored private let userID: String

  init(services: AppServices, userID: String, initialCode: String = "") {
    self.services = services
    self.userID = userID
    code = initialCode.uppercased()
    isOnline = services.connectivity.isOnline
  }

  var joinedSessionID: String? { joinedSession?.id }
  var canJoin: Bool {
    !isLoading && joinedSession == nil
      && !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  func observeConnectivity() async {
    for await online in services.connectivity.updates() {
      if Task.isCancelled { return }
      isOnline = online
    }
  }

  func joinTapped() async {
    guard canJoin else { return }
    errorMessage = nil
    guard let normalized = SessionCode.normalize(code) else {
      errorMessage = String(localized: "join.notFound")
      return
    }
    guard services.auth.currentUserID == userID, !userID.isEmpty else {
      errorMessage = String(localized: "join.signInAgain")
      return
    }
    guard services.connectivity.isOnline else {
      errorMessage = String(localized: "join.offline")
      return
    }
    isLoading = true
    defer { isLoading = false }
    do {
      let session = try await services.sessions.joinSession(code: normalized)
      guard services.auth.currentUserID == userID else {
        errorMessage = String(localized: "join.signInAgain")
        return
      }
      code = normalized
      joinedSession = session
    } catch is CancellationError {
      return
    } catch {
      switch error as? SessionError {
      case .notFound, .invalidInput: errorMessage = String(localized: "join.notFound")
      case .offline: errorMessage = String(localized: "join.offline")
      case .full: errorMessage = String(localized: "join.full")
      case .unauthenticated: errorMessage = String(localized: "join.signInAgain")
      default: errorMessage = String(localized: "join.failure")
      }
    }
  }
}
