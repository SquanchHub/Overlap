import OverlapCore

/// Reads every account's saved availability for the Compare screen (T-17). See design.md §4.8.
protocol AvailabilityDirectory: Sendable {
  /// Emits all saved records, then again whenever any of them changes.
  func allAvailability() -> AsyncThrowingStream<[UserAvailability], Error>
}
