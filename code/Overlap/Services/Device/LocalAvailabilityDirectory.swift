import Foundation
import OverlapCore

/// A fresh local snapshot for Compare when Firebase is not configured.
/// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-calendar-backend-integration.md.
struct LocalAvailabilityDirectory: AvailabilityDirectory {
  let userID: String
  let email: String
  var directory: URL?
  var additionalRecords: [UserAvailability]?

  enum LoadError: Error { case unreadableAvailability }

  func allAvailability() -> AsyncThrowingStream<[UserAvailability], Error> {
    AsyncThrowingStream { continuation in
      let task = Task { @MainActor in
        guard !Task.isCancelled else {
          continuation.finish()
          return
        }
        let store = LocalDayMarksStore(userID: userID, directory: directory)
        let current = store.availability(email: email)
        guard store.syncStatus != .failed else {
          continuation.finish(throwing: LoadError.unreadableAvailability)
          return
        }
        let others = additionalRecords ?? FakeAvailabilityDirectory().records
        continuation.yield([current] + others.filter { $0.userId != userID })
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }
}
