/// Availability for a wall-clock interval on a calendar day.
/// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-slot-availability.md.
public struct AvailabilityTimeSlot: Equatable, Identifiable, Sendable {
  public let startMinute: Int
  public let endMinute: Int
  public let isAvailable: Bool

  /// Availability changes never change the interval's identity.
  public var id: Range<Int> { startMinute..<endMinute }

  public init?(startMinute: Int, endMinute: Int, isAvailable: Bool) {
    guard (0..<1440).contains(startMinute), endMinute > startMinute, endMinute <= 1440 else {
      return nil
    }
    self.startMinute = startMinute
    self.endMinute = endMinute
    self.isAvailable = isAvailable
  }
}
