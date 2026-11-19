import Foundation
import Observation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-start-session.md.
@MainActor
@Observable
final class StartSessionViewModel {
  var name = ""
  var startDate: Date
  private(set) var isLoading = false
  private(set) var isOnline: Bool
  private(set) var errorMessage: String?
  private(set) var createdSession: Session?

  @ObservationIgnored private let services: AppServices
  @ObservationIgnored private let userID: String
  @ObservationIgnored private let timeZone: TimeZone

  init(services: AppServices, userID: String, date: Date = .now, timeZone: TimeZone = .current) {
    self.services = services
    self.userID = userID
    self.timeZone = timeZone
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    startDate = calendar.startOfDay(for: date)
    isOnline = services.connectivity.isOnline
  }

  var canCreate: Bool {
    !isLoading && createdSession == nil
      && (1...60).contains(name.trimmingCharacters(in: .whitespacesAndNewlines).count)
  }

  func observeConnectivity() async {
    for await online in services.connectivity.updates() {
      if Task.isCancelled { return }
      isOnline = online
    }
  }

  func createTapped() async {
    guard canCreate else { return }
    guard services.auth.currentUserID == userID, !userID.isEmpty else {
      errorMessage = String(localized: "start.signInAgain")
      return
    }
    guard services.connectivity.isOnline else {
      errorMessage = String(localized: "start.offline")
      return
    }
    errorMessage = nil
    isLoading = true
    defer { isLoading = false }
    do {
      let session = try await services.sessions.createSession(
        name: name, grid: .standard(startDay: startDate, timeZone: timeZone))
      guard services.auth.currentUserID == userID else {
        errorMessage = String(localized: "start.signInAgain")
        return
      }
      createdSession = session
    } catch is CancellationError {
      return
    } catch {
      switch error as? SessionError {
      case .offline: errorMessage = String(localized: "start.offline")
      case .unauthenticated: errorMessage = String(localized: "start.signInAgain")
      default: errorMessage = String(localized: "start.failure")
      }
    }
  }
}
