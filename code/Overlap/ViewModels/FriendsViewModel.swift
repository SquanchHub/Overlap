import Foundation
import Observation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// The Friends tab (T-35, AC-19; design.md §4.10): the list by name, adding by email, removing.
@MainActor
@Observable
final class FriendsViewModel {
  enum LoadState: Equatable { case loading, loaded, failed }

  private(set) var loadState = LoadState.loading
  private(set) var friends: [UserProfile] = []
  var email = ""
  private(set) var isAdding = false
  private(set) var removingID: String?
  /// A confirmation such as "Added Kush."
  private(set) var message: String?
  private(set) var errorMessage: String?

  @ObservationIgnored private let userID: String
  @ObservationIgnored private let services: AppServices

  init(userID: String, services: AppServices) {
    self.userID = userID
    self.services = services
  }

  var canAdd: Bool { !isAdding && EmailAddress.normalize(email) != nil }

  func start() async {
    do {
      for try await list in services.friends.friends(userID: userID) {
        friends = list
        loadState = .loaded
      }
    } catch is CancellationError {
      return
    } catch {
      loadState = .failed
      errorMessage = FriendMessages.text(for: error)
    }
  }

  func addTapped() async {
    guard canAdd else {
      if EmailAddress.normalize(email) == nil {
        errorMessage = FriendMessages.text(for: FriendError.invalidEmail)
      }
      return
    }
    isAdding = true
    errorMessage = nil
    message = nil
    defer { isAdding = false }
    do {
      let friend = try await services.friends.addFriend(email: email)
      email = ""
      message = String(localized: "friends.added \(friend.displayName)")
      // Show the friend right away; the listener confirms it.
      if !friends.contains(where: { $0.userId == friend.userId }) {
        friends = FriendList.sorted(friends + [friend])
      }
    } catch is CancellationError {
      return
    } catch {
      errorMessage = FriendMessages.text(for: error)
    }
  }

  func removeTapped(id: String) async {
    guard removingID == nil, let friend = friends.first(where: { $0.userId == id }) else { return }
    removingID = id
    errorMessage = nil
    message = nil
    defer { removingID = nil }
    do {
      try await services.friends.removeFriend(id: id)
      friends.removeAll { $0.userId == id }
      message = String(localized: "friends.removed \(friend.displayName)")
    } catch is CancellationError {
      return
    } catch {
      errorMessage = FriendMessages.text(for: error)
    }
  }
}
