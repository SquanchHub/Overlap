import Foundation

// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.

/// An in-memory calendar for tests and `-useFakeServices` launches (T-25a).
///
/// By default access is granted, and the calendar has one busy hour at the very start of
/// whatever interval is asked for, so an import always marks a known pair of slots busy.
final class FakeCalendarService: CalendarService, @unchecked Sendable {
  private let lock = NSRecursiveLock()
  private var granted: Bool
  private var busy: (@Sendable (DateInterval) -> [DateInterval])
  private var failure: (any Error)?
  private var accessRequests = 0

  init(
    granted: Bool = true,
    busy: @escaping @Sendable (DateInterval) -> [DateInterval] = FakeCalendarService.firstHour
  ) {
    self.granted = granted
    self.busy = busy
  }

  /// One busy hour at the start of the requested interval.
  static let firstHour: @Sendable (DateInterval) -> [DateInterval] = { interval in
    [DateInterval(start: interval.start, duration: 3600)]
  }

  var accessRequestCount: Int { lock.withLock { accessRequests } }

  func requestReadAccess() async -> Bool {
    lock.withLock {
      accessRequests += 1
      return granted
    }
  }

  func busyIntervals(in interval: DateInterval) async throws -> [DateInterval] {
    let (failure, busy) = lock.withLock { (self.failure, self.busy) }
    if let failure { throw failure }
    return busy(interval)
  }

  func setGranted(_ value: Bool) { lock.withLock { granted = value } }
  func setBusy(_ value: @escaping @Sendable (DateInterval) -> [DateInterval]) {
    lock.withLock { busy = value }
  }
  func setFailure(_ error: (any Error)?) { lock.withLock { failure = error } }
}
