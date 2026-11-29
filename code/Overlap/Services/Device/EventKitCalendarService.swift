import EventKit
import Foundation

// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.

/// Reads busy times from every calendar on the iPhone through EventKit (T-25a, AC-17).
/// That includes Google and Outlook accounts added in iOS Settings. Only start and end times
/// leave this type (AC-14). See design.md §4.4.
final class EventKitCalendarService: CalendarService, @unchecked Sendable {
  private let store = EKEventStore()

  func requestReadAccess() async -> Bool {
    switch EKEventStore.authorizationStatus(for: .event) {
    case .fullAccess:
      return true
    case .notDetermined:
      let granted = (try? await store.requestFullAccessToEvents()) ?? false
      // A store created before access was granted can hold stale (empty) sources.
      if granted { store.reset() }
      return granted
    default:
      // Denied, restricted (for example by Screen Time), or write-only (Add to Calendar).
      return false
    }
  }

  func busyIntervals(in interval: DateInterval) async throws -> [DateInterval] {
    guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
      throw CalendarAccessError.denied
    }
    let predicate = store.predicateForEvents(
      withStart: interval.start, end: interval.end, calendars: nil)
    return store.events(matching: predicate).compactMap { event in
      let isBusy = Self.isBusy(
        isAllDay: event.isAllDay, availability: event.availability, status: event.status,
        currentUserStatus: event.attendees?.first(where: \.isCurrentUser)?.participantStatus)
      guard isBusy, let start = event.startDate, let end = event.endDate, start < end else {
        return nil
      }
      return DateInterval(start: start, end: end)
    }
  }

  /// The design.md §4.4 rule: an event makes you busy unless it is all-day, marked Free,
  /// canceled, or declined by you. `currentUserStatus` is nil when you aren't an attendee
  /// (for example, an event you created with no invitees).
  static func isBusy(
    isAllDay: Bool, availability: EKEventAvailability, status: EKEventStatus,
    currentUserStatus: EKParticipantStatus?
  ) -> Bool {
    !isAllDay && availability != .free && status != .canceled && currentUserStatus != .declined
  }
}

enum CalendarAccessError: Error, Equatable {
  case denied
}
