import FirebaseCore
import Foundation
import OverlapCore

/// Picks the availability implementations until `AppServices` exists. See design.md §4.8.
///
/// Uses Firestore when Firebase is configured (a `GoogleService-Info.plist` is present) and the
/// app wasn't launched with `-useFakeServices`; otherwise in-memory marks and sample accounts.
@MainActor
enum AvailabilityServices {
  static var usesFirebase: Bool {
    !ProcessInfo.processInfo.arguments.contains("-useFakeServices") && FirebaseApp.app() != nil
  }

  static func marksStore(userID: String, email: String) -> any DayMarksStore {
    if usesFirebase, !userID.isEmpty {
      return FirestoreDayMarksStore(userID: userID, email: email)
    }
    return InMemoryDayMarksStore()
  }

  static func directory() -> any AvailabilityDirectory {
    usesFirebase ? FirestoreAvailabilityDirectory() : FakeAvailabilityDirectory()
  }
}
