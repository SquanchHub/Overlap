@preconcurrency import FirebaseFirestore
import Foundation
import Observation
import OverlapCore

/// Saves the Calendar tab's marks to `availability/{uid}` and reads them back (T-17).
///
/// Reads come from memory; writes update memory first, then go to Firestore's cache without
/// waiting for the server, so the screen never blocks. See design.md §4.8.
@MainActor
@Observable
final class FirestoreDayMarksStore: DayMarksStore, MarksSyncReporting {
  private(set) var syncStatus: MarksSyncStatus = .loading
  private var draft = AvailabilityDraft()

  @ObservationIgnored private let userID: String
  @ObservationIgnored private let email: String
  @ObservationIgnored private let listener = ListenerBox()
  @ObservationIgnored private var started = false
  @ObservationIgnored private var hasLoaded = false
  @ObservationIgnored private var listenerFailed = false
  @ObservationIgnored private var lastWriteFailed = false
  @ObservationIgnored private var hasPendingWrites = false

  /// Stores only its arguments; listening starts on the first read (see design.md §1).
  init(userID: String, email: String) {
    self.userID = userID
    self.email = email
  }

  func marks(on day: CalendarDate) -> Set<Int> {
    startIfNeeded()
    return draft.days[day] ?? []
  }

  func setMarks(_ minutes: Set<Int>, on day: CalendarDate) {
    startIfNeeded()
    // AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-calendar-backend-integration.md.
    let validMinutes = CalendarDay(date: day, availableMinutes: minutes).availableMinutes
    draft.setMarks(validMinutes, on: day)
    updateStatus()
    let dayValue: Any =
      validMinutes.isEmpty ? FieldValue.delete() : UserAvailability.storedMinutes(validMinutes)
    let fields: [String: Any] = [
      "userId": userID,
      "email": email,
      "timeZoneID": TimeZone.current.identifier,
      "days": [day.isoString: dayValue],
      "updatedAt": FieldValue.serverTimestamp(),
    ]
    // Not awaited: the completion runs only once the server answers (design.md §4.6).
    document.setData(fields, merge: true) { [weak self] error in
      let failed = error != nil
      guard let self else { return }
      Task { @MainActor in self.writeFinished(failed: failed) }
    }
  }

  func markedDays(in month: CalendarMonth) -> [CalendarDate: Int] {
    startIfNeeded()
    return draft.days.filter { CalendarMonth(containing: $0.key) == month }.mapValues(\.count)
  }

  private var document: DocumentReference {
    Firestore.firestore().collection("availability").document(userID)
  }

  private func startIfNeeded() {
    guard !started else { return }
    started = true
    let registration = document.addSnapshotListener(includeMetadataChanges: true) {
      [weak self] snapshot, _ in
      // An error arrives with a nil snapshot; the screen shows "couldn't save" for it.
      let update: SnapshotUpdate
      if let snapshot {
        let record =
          snapshot.exists
          ? UserAvailability(documentID: snapshot.documentID, fields: snapshot.data() ?? [:])
          : nil
        update = .loaded(days: record?.days ?? [:], pending: snapshot.metadata.hasPendingWrites)
      } else {
        update = .failed
      }
      guard let self else { return }
      Task { @MainActor in self.apply(update) }
    }
    listener.set(registration)
  }

  private enum SnapshotUpdate: Sendable {
    case loaded(days: [CalendarDate: Set<Int>], pending: Bool)
    case failed
  }

  private func apply(_ update: SnapshotUpdate) {
    switch update {
    case .loaded(let days, let pending):
      // Preserve newer edits even when the initial snapshot arrives after a tap.
      // AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t17-save-order.md.
      draft.applySnapshot(days, hasPendingWrites: pending)
      hasLoaded = true
      listenerFailed = false
      hasPendingWrites = pending
    case .failed:
      listenerFailed = true
    }
    updateStatus()
  }

  private func writeFinished(failed: Bool) {
    lastWriteFailed = failed
    updateStatus()
  }

  private func updateStatus() {
    syncStatus =
      if listenerFailed || lastWriteFailed {
        .failed
      } else if !hasLoaded {
        .loading
      } else if hasPendingWrites || draft.hasUnacknowledgedEdits {
        .savedOnDevice
      } else {
        .saved
      }
  }
}
