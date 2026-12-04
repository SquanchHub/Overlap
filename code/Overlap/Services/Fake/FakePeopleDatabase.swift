import Foundation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// In-memory profiles, email index, and friends lists, shared by fake clients the way real
/// clients share Firestore (T-35, design.md §4.10).
final class FakePeopleDatabase: @unchecked Sendable {
  // A stream may remove its listener synchronously when yield/finish terminates it.
  private let lock = NSRecursiveLock()
  private var profiles: [String: UserProfile]
  private var emails: [String: String]
  private var friends: [String: Set<String>] = [:]
  private var listeners: [UUID: @Sendable () -> Void] = [:]

  /// `emails` maps a lowercased email to a user ID. `friendships` are added both ways.
  init(
    profiles: [UserProfile] = [], emails: [String: String] = [:],
    friendships: [(String, String)] = []
  ) {
    self.profiles = Dictionary(
      profiles.map { ($0.userId, $0) }, uniquingKeysWith: { _, last in last })
    self.emails = emails
    for (a, b) in friendships {
      self.friends[a, default: []].insert(b)
      self.friends[b, default: []].insert(a)
    }
  }

  var listenerCount: Int { lock.withLock { listeners.count } }

  func profile(_ userID: String) -> UserProfile? { lock.withLock { profiles[userID] } }

  func userID(forEmail email: String) -> String? { lock.withLock { emails[email] } }

  func friendIDs(of userID: String) -> Set<String> { lock.withLock { friends[userID] ?? [] } }

  func areFriends(_ a: String, _ b: String) -> Bool {
    lock.withLock { friends[a]?.contains(b) ?? false }
  }

  /// Saves the profile and, when given, points the email at this user.
  func setProfile(_ profile: UserProfile, email: String?) {
    lock.withLock {
      profiles[profile.userId] = profile
      if let email { emails[email] = profile.userId }
      publish()
    }
  }

  /// Links two users both ways. Like the rules, both need a profile and they must differ.
  func link(_ a: String, _ b: String) throws {
    try lock.withLock {
      guard a != b else { throw FriendError.isYou }
      guard profiles[a] != nil else { throw FriendError.needsName }
      guard profiles[b] != nil else { throw FriendError.noAccount }
      friends[a, default: []].insert(b)
      friends[b, default: []].insert(a)
      publish()
    }
  }

  func unlink(_ a: String, _ b: String) {
    lock.withLock {
      friends[a]?.remove(b)
      friends[b]?.remove(a)
      publish()
    }
  }

  /// Calls `listener` now and after every change.
  func observe(_ listener: @escaping @Sendable () -> Void) -> @Sendable () -> Void {
    let id = UUID()
    lock.withLock {
      listeners[id] = listener
      listener()
    }
    return { [weak self] in
      _ = self?.lock.withLock { self?.listeners.removeValue(forKey: id) }
    }
  }

  /// A stream of `transform()` after every change, for `userID` only while they stay signed in.
  func stream<Value: Sendable>(
    auth: any AuthService, userID: String,
    transform: @escaping @Sendable () throws -> Value
  ) -> AsyncThrowingStream<Value, Error> {
    let (stream, continuation) = AsyncThrowingStream<Value, Error>.makeStream(
      bufferingPolicy: .bufferingNewest(1))
    guard !userID.isEmpty, auth.currentUserID == userID else {
      continuation.finish(throwing: FriendError.unauthenticated)
      return stream
    }
    let box = ListenerBox()
    continuation.onTermination = { _ in box.remove() }
    let remove = observe {
      guard auth.currentUserID == userID else {
        continuation.finish(throwing: FriendError.unauthenticated)
        return
      }
      do { continuation.yield(try transform()) } catch { continuation.finish(throwing: error) }
    }
    let authTask = Task {
      for await uid in auth.authStateChanges() {
        if Task.isCancelled { break }
        if uid != userID {
          continuation.finish(throwing: FriendError.unauthenticated)
          break
        }
      }
    }
    box.set {
      remove()
      authTask.cancel()
    }
    return stream
  }

  // Called only under lock.
  private func publish() {
    for listener in Array(listeners.values) { listener() }
  }
}
