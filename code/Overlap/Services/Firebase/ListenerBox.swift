import Foundation

/// Holds a Firestore listener so it can be removed from a `@Sendable` closure or a deinit.
/// See design.md §1 (Listener streams).
final class ListenerBox: @unchecked Sendable {
  private let lock = NSLock()
  private var removal: (@Sendable () -> Void)?
  private var cancelled = false

  /// The removal closure must be safe to invoke from any thread, like Firestore's remove().
  /// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
  func set(_ removal: @escaping @Sendable () -> Void) {
    let previous = lock.withLock { () -> (@Sendable () -> Void)? in
      guard !cancelled else { return removal }
      let previous = self.removal
      self.removal = removal
      return previous
    }
    previous?()
  }

  func remove() {
    let previous = lock.withLock { () -> (@Sendable () -> Void)? in
      cancelled = true
      let previous = removal
      removal = nil
      return previous
    }
    previous?()
  }

  deinit {
    remove()
  }
}
