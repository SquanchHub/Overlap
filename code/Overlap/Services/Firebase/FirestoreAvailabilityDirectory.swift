@preconcurrency import FirebaseFirestore
import OverlapCore

/// Every account's saved availability, live from the `availability` collection (T-17).
/// See design.md §4.8.
final class FirestoreAvailabilityDirectory: AvailabilityDirectory, @unchecked Sendable {
  func allAvailability() -> AsyncThrowingStream<[UserAvailability], Error> {
    AsyncThrowingStream { continuation in
      let box = ListenerBox()
      continuation.onTermination = { _ in box.remove() }
      let registration = Firestore.firestore().collection("availability")
        .addSnapshotListener { snapshot, error in
          if let error {
            continuation.finish(throwing: error)
            return
          }
          guard let snapshot else { return }
          let records = snapshot.documents.compactMap {
            UserAvailability(documentID: $0.documentID, fields: $0.data())
          }
          continuation.yield(records)
        }
      let token = FirestoreListenerToken(registration)
      box.set { token.remove() }
    }
  }
}
