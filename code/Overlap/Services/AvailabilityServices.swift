import FirebaseCore
import Foundation
import OverlapCore

/// Picks the availability implementations until `AppServices` exists. See design.md §4.8.
///
/// Uses Firestore when Firebase is configured (a `GoogleService-Info.plist` is present) and the
/// app wasn't launched with `-useFakeServices`; otherwise account-scoped local marks
/// and sample accounts.
/// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-load-saved-availability.md.
@MainActor
enum AvailabilityServices {
  static var usesFirebase: Bool {
    !ProcessInfo.processInfo.arguments.contains("-useFakeServices") && FirebaseApp.app() != nil
  }

  static func marksStore(userID: String, email: String) -> any DayMarksStore {
    guard !userID.isEmpty else { return InMemoryDayMarksStore() }
    if usesFirebase {
      return FirestoreDayMarksStore(userID: userID, email: email)
    }
    return LocalDayMarksStore(userID: userID)
  }

  static func busyStore(userID: String, email: String) -> any DayMarksStore {
    if usesFirebase {
      return FirestoreDayMarksStore(userID: userID, email: email, collection: "busyAvailability")
    }
    return LocalDayMarksStore(userID: userID, filePrefix: "busy")
  }

  static func directory(userID: String = "", email: String = "") -> any AvailabilityDirectory {
    if usesFirebase { return FirestoreAvailabilityDirectory() }
    guard !userID.isEmpty else { return FakeAvailabilityDirectory() }
    return LocalAvailabilityDirectory(userID: userID, email: email)
  }
}
