@preconcurrency import FirebaseFirestore
import Foundation

/// Holds a Firestore listener so it can be removed from a `@Sendable` closure or a deinit.
/// See design.md §1 (Listener streams).
final class ListenerBox: @unchecked Sendable {
  private let lock = NSLock()
  private var registration: (any ListenerRegistration)?

  func set(_ registration: any ListenerRegistration) {
    lock.withLock {
      self.registration?.remove()
      self.registration = registration
    }
  }

  func remove() {
    lock.withLock {
      registration?.remove()
      registration = nil
    }
  }

  deinit {
    registration?.remove()
  }
}
