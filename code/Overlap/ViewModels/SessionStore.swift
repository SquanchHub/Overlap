import SwiftUI

// Auth state and app preferences. Sessions live in Firestore (T-22, design.md §4.9); the M1
// phone-only sessions were removed. AI assistance: Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
@MainActor
final class SessionStore: ObservableObject {
  @Published var currentUserID: String?
  @Published var email: String?
  @Published var reminders = true { didSet { savePreferences() } }
  @Published var appearance = "Match iPhone" { didSet { savePreferences() } }

  private let defaults: UserDefaults
  private let authService: AuthService
  private var authTask: Task<Void, Never>?

  var userID: String { currentUserID ?? "" }
  var firstName: String {
    let identifier = email ?? userID
    let part = identifier.split(separator: "@").first ?? "friend"
    return String(part).capitalized
  }
  var colorScheme: ColorScheme? {
    appearance == "Dark" ? .dark : appearance == "Light" ? .light : nil
  }

  init(defaults: UserDefaults = .standard, authService: any AuthService) {
    self.defaults = defaults
    self.authService = authService
    self.currentUserID = authService.currentUserID
    self.email = authService.currentUserEmail

    // No migration (design.md §4.9): mock sessions from M1 are deleted, not copied.
    defaults.removeObject(forKey: "overlap.sessions")
    let savedReminders = defaults.object(forKey: "overlap.reminders") as? Bool ?? true
    let savedAppearance = defaults.string(forKey: "overlap.appearance") ?? "Match iPhone"
    reminders = savedReminders
    appearance = savedAppearance

    listenToAuth()
  }

  deinit {
    authTask?.cancel()
  }

  private func listenToAuth() {
    let changes = authService.authStateChanges()
    authTask = Task { [weak self] in
      for await uid in changes {
        guard let self else { return }
        guard uid == self.authService.currentUserID else { continue }
        self.currentUserID = uid
        self.email = self.authService.currentUserEmail
      }
    }
  }

  func signIn(email: String, password: String, creating: Bool) async -> String? {
    let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard normalized.split(separator: "@", omittingEmptySubsequences: false).count == 2,
      !normalized.hasPrefix("@"), !normalized.hasSuffix("@"),
      !normalized.contains(where: { $0.isWhitespace })
    else { return "Enter a valid email address." }
    guard password.count >= 6 else { return "Use a password with at least 6 characters." }

    do {
      if creating {
        try await authService.signUp(email: normalized, password: password)
      } else {
        try await authService.signIn(email: normalized, password: password)
      }
      self.currentUserID = authService.currentUserID
      self.email = authService.currentUserEmail
      return nil
    } catch {
      return error.localizedDescription
    }
  }

  func signOut() {
    do {
      try authService.signOut()
      self.currentUserID = nil
      self.email = nil
    } catch {
      print("Error signing out: \(error)")
    }
  }

  private func savePreferences() {
    defaults.set(reminders, forKey: "overlap.reminders")
    defaults.set(appearance, forKey: "overlap.appearance")
  }
}
