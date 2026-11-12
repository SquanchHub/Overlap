@preconcurrency import FirebaseFirestore

/// Firestore supports removing a registration on any thread; the imported protocol is not Sendable.
/// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
final class FirestoreListenerToken: @unchecked Sendable {
  private let registration: any ListenerRegistration

  init(_ registration: any ListenerRegistration) {
    self.registration = registration
  }

  func remove() { registration.remove() }
}
