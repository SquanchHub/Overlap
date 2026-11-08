/// A civil date and its available wall-clock start minutes, independent of the UI.
/// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-day-model.md.
public struct CalendarDay: Equatable, Codable, Identifiable, Sendable {
  public let date: CalendarDate
  public private(set) var availableMinutes: Set<Int>

  public var id: CalendarDate { date }

  public init(date: CalendarDate, availableMinutes: Set<Int> = []) {
    self.date = date
    self.availableMinutes = Set(UserAvailability.storedMinutes(availableMinutes))
  }

  public mutating func setAvailable(_ available: Bool, at minute: Int) {
    guard (0..<1440).contains(minute) else { return }
    if available {
      availableMinutes.insert(minute)
    } else {
      availableMinutes.remove(minute)
    }
  }

  /// Reconstructs availability intervals for a grid without changing saved marks.
  /// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-slot-availability.md.
  public func timeSlots(startMinutes: [Int], durationMinutes: Int = 60) -> [AvailabilityTimeSlot] {
    guard (1...1440).contains(durationMinutes) else { return [] }
    return Set(startMinutes).sorted().compactMap { minute in
      guard (0..<1440).contains(minute), minute <= 1440 - durationMinutes else { return nil }
      return AvailabilityTimeSlot(
        startMinute: minute, endMinute: minute + durationMinutes,
        isAvailable: availableMinutes.contains(minute))
    }
  }

  private enum CodingKeys: String, CodingKey { case date, availableMinutes }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      date: try container.decode(CalendarDate.self, forKey: .date),
      availableMinutes: Set(try container.decode([Int].self, forKey: .availableMinutes)))
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(date, forKey: .date)
    try container.encode(availableMinutes.sorted(), forKey: .availableMinutes)
  }
}
