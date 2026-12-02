@preconcurrency import FirebaseFirestore
import Foundation
import Observation
import OverlapCore

/// Saves Calendar marks to `availability/{uid}` without blocking on a server response.
/// See design.md §4.8. Initializers only store arguments; listening starts on the first read.
/// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
@MainActor
@Observable
final class FirestoreDayMarksStore: DayMarksStore, MarksSyncRetrying {
  private var state = CalendarSyncState()
  var syncStatus: MarksSyncStatus { state.status }

  @ObservationIgnored private let userID: String
  @ObservationIgnored private let email: String
  @ObservationIgnored private let collection: String
  @ObservationIgnored private var listener = ListenerBox()
  @ObservationIgnored private var listenerGeneration = 0
  @ObservationIgnored private var started = false

  init(userID: String, email: String, collection: String = "availability") {
    self.userID = userID
    self.email = email
    self.collection = collection
  }

  func marks(on day: CalendarDate) -> Set<Int> {
    startIfNeeded()
    return state.days[day] ?? []
  }

  func setMarks(_ minutes: Set<Int>, on day: CalendarDate) {
    startIfNeeded()
    let validMinutes = CalendarDay(date: day, availableMinutes: minutes).availableMinutes
    let revision = state.beginWrite(validMinutes, on: day)
    write(validMinutes, on: day, revision: revision)
  }

  func markedDays(in month: CalendarMonth) -> [CalendarDate: Int] {
    startIfNeeded()
    return state.days.filter { CalendarMonth(containing: $0.key) == month }.mapValues(\.count)
  }

  func retrySync() {
    guard syncStatus == .failed else { return }
    listenerGeneration += 1
    listener.remove()
    listener = ListenerBox()
    started = false
    state.prepareForRetry()
    startIfNeeded()
    // Replay day patches, including clears, rather than replacing an unloaded account.
    for (day, minutes) in state.pendingEdits {
      let revision = state.beginWrite(minutes, on: day)
      write(minutes, on: day, revision: revision)
    }
  }

  private var document: DocumentReference {
    Firestore.firestore().collection(collection).document(userID)
  }

  private func write(_ minutes: Set<Int>, on day: CalendarDate, revision: Int) {
    let dayValue: Any =
      minutes.isEmpty ? FieldValue.delete() : UserAvailability.storedMinutes(minutes)
    let fields: [String: Any] = [
      "userId": userID,
      "email": email,
      "timeZoneID": TimeZone.current.identifier,
      "days": [day.isoString: dayValue],
      "updatedAt": FieldValue.serverTimestamp(),
    ]
    // Completion waits for the server; the cache and screen update immediately.
    document.setData(fields, merge: true) { [weak self] error in
      let failed = error != nil
      guard let self else { return }
      Task { @MainActor in
        self.state.writeFinished(on: day, revision: revision, failed: failed)
      }
    }
  }

  private func startIfNeeded() {
    guard !started else { return }
    started = true
    let generation = listenerGeneration
    let waitForInitialServerRead = collection == "busyAvailability"
    let registration = document.addSnapshotListener(includeMetadataChanges: true) {
      [weak self] snapshot, error in
      let update: SnapshotUpdate
      if error == nil, let snapshot {
        if waitForInitialServerRead && snapshot.metadata.isFromCache
          && !snapshot.exists && !snapshot.metadata.hasPendingWrites
        {
          return
        }
        let record =
          snapshot.exists
          ? UserAvailability(documentID: snapshot.documentID, fields: snapshot.data() ?? [:])
          : nil
        update = .loaded(
          days: record?.days ?? [:], pending: snapshot.metadata.hasPendingWrites,
          fromCache: snapshot.metadata.isFromCache)
      } else {
        update = .failed
      }
      guard let self else { return }
      Task { @MainActor in
        // A cancelled listener can already have callbacks queued on the main actor.
        guard self.listenerGeneration == generation else { return }
        switch update {
        case .loaded(let days, let pending, let fromCache):
          self.state.receive(days, hasPendingWrites: pending, isFromCache: fromCache)
        case .failed:
          self.state.listenerDidFail()
        }
      }
    }
    let token = FirestoreListenerToken(registration)
    listener.set { token.remove() }
  }

  private enum SnapshotUpdate: Sendable {
    case loaded(days: [CalendarDate: Set<Int>], pending: Bool, fromCache: Bool)
    case failed
  }
}
