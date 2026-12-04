import Foundation
import Observation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// The signed-in user's display name (T-35, AC-18; design.md §4.10): the first-time "What's
/// your name?" prompt, the Account name field, and Home's greeting. One per signed-in user.
@MainActor
@Observable
final class ProfileViewModel {
  enum LoadState: Equatable { case loading, loaded, failed }

  private(set) var loadState = LoadState.loading
  private(set) var profile: UserProfile?
  /// The text field; starts as a suggestion from the email, then the saved name.
  var nameDraft: String
  private(set) var isSaving = false
  private(set) var errorMessage: String?

  let userID: String
  @ObservationIgnored private let services: AppServices

  init(userID: String, services: AppServices) {
    self.userID = userID
    self.services = services
    nameDraft = DisplayName.suggestion(fromEmail: services.auth.currentUserEmail)
  }

  /// True once we know the user has no name yet, so `RootView` shows the prompt.
  var needsName: Bool { loadState == .loaded && profile == nil }
  var displayName: String? { profile?.displayName }
  /// The first word of the name, for "Hi, Arsalan."
  var firstName: String? { profile?.displayName.split(separator: " ").first.map(String.init) }

  var canSave: Bool {
    guard !isSaving, let name = DisplayName.normalize(nameDraft) else { return false }
    return name != profile?.displayName
  }

  func start() async {
    do {
      for try await value in services.profiles.profile(userID: userID) {
        let previous = profile?.displayName
        profile = value
        // Follow a change from another device unless the user is mid-edit.
        if let name = value?.displayName, previous == nil || nameDraft == previous {
          nameDraft = name
        }
        loadState = .loaded
      }
    } catch is CancellationError {
      return
    } catch {
      // Without a profile stream the app still works; it just can't ask for a name.
      if loadState == .loading { loadState = .failed }
    }
  }

  /// Saves the name; returns true when it worked.
  @discardableResult
  func saveTapped() async -> Bool {
    guard canSave else {
      if DisplayName.normalize(nameDraft) == nil {
        errorMessage = String(localized: "name.error.invalid")
      }
      return false
    }
    isSaving = true
    errorMessage = nil
    defer { isSaving = false }
    do {
      let saved = try await services.profiles.setDisplayName(nameDraft)
      profile = saved
      nameDraft = saved.displayName
      loadState = .loaded
      return true
    } catch is CancellationError {
      return false
    } catch {
      errorMessage = FriendMessages.text(for: error)
      return false
    }
  }
}
