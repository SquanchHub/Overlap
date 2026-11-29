// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
import Foundation

/// One participant's confirmed free slots in a session, stored at
/// `sessions/{sessionId}/availability/{uid}` (T-21). See design.md §4.1.
///
/// The document exists only after the participant's first Confirm, so having an `Availability`
/// means "responded", even when `slots` is empty ("not free at any of these times").
public struct Availability: Codable, Equatable, Sendable {
  public enum Source: String, Codable, Sendable {
    case manual
    case calendar
  }

  public var userId: String
  /// Free slot indices into the session's `GridSpec`, sorted and unique when written by the app.
  public var slots: [Int]
  public var confirmedAt: Date
  public var source: Source

  public init(userId: String, slots: [Int], confirmedAt: Date, source: Source) {
    self.userId = userId
    self.slots = slots
    self.confirmedAt = confirmedAt
    self.source = source
  }

  /// The record Confirm writes: `slots` sorted and de-duplicated (design.md §4.4).
  public init(userId: String, freeSlots: Set<Int>, confirmedAt: Date, source: Source) {
    self.init(userId: userId, slots: freeSlots.sorted(), confirmedAt: confirmedAt, source: source)
  }
}
