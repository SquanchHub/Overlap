import Foundation

// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.

/// Reads busy times from the calendars on this device, for calendar import (T-25a, AC-17).
/// Only `DateInterval`s are returned: no titles, locations, notes, or attendees (AC-14).
/// See design.md §4.4 and §5.4.
protocol CalendarService: Sendable {
  /// Asks for full calendar access the first time; afterwards returns the saved answer.
  func requestReadAccess() async -> Bool
  /// Busy times that overlap `interval`, from every calendar on the device.
  func busyIntervals(in interval: DateInterval) async throws -> [DateInterval]
}
