import Foundation

/// One account's saved free times, as stored in Firestore at `availability/{userId}` (T-17).
///
/// `days` maps a `"yyyy-MM-dd"` civil date to the minutes after local midnight the user marked
/// free on that day. See design.md §4.8.
public struct UserAvailability: Equatable, Codable, Sendable {
  public var userId: String
  public var email: String
  public var timeZoneID: String
  public var days: [CalendarDate: Set<Int>]

  public init(
    userId: String, email: String, timeZoneID: String, days: [CalendarDate: Set<Int>] = [:]
  ) {
    self.userId = userId
    self.email = email
    self.timeZoneID = timeZoneID
    self.days = days.filter { !$0.value.isEmpty }
  }

  /// The minutes marked free on `day`; empty when the day has no marks.
  public func marks(on day: CalendarDate) -> Set<Int> {
    days[day] ?? []
  }

  /// Reconstructs a day without depending on the screen's current grid.
  /// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-day-model.md.
  public func calendarDay(on date: CalendarDate) -> CalendarDay {
    CalendarDay(date: date, availableMinutes: marks(on: date))
  }

  /// Replaces one date's marks, retaining all other dates and account metadata.
  public mutating func setDay(_ day: CalendarDay) {
    days[day.date] = day.availableMinutes.isEmpty ? nil : day.availableMinutes
  }

  /// True when the user hasn't marked any time on any day.
  public var isEmpty: Bool { days.isEmpty }

  /// Builds a record from a Firestore document's fields, keeping only what is well formed.
  ///
  /// The security rules can't check every entry in `days`, so this skips keys that aren't valid
  /// dates, minutes outside `0..<1440`, and values that aren't integers, instead of failing the
  /// whole record. Returns nil only when `userId` doesn't match `documentID`.
  public init?(documentID: String, fields: [String: Any]) {
    guard (fields["userId"] as? String) == documentID else { return nil }
    var parsed: [CalendarDate: Set<Int>] = [:]
    for (key, value) in fields["days"] as? [String: Any] ?? [:] {
      guard let day = CalendarDate(isoString: key), let list = value as? [Any] else { continue }
      let minutes = Set(list.compactMap(Self.minute(from:)))
      if !minutes.isEmpty { parsed[day] = minutes }
    }
    self.init(
      userId: documentID,
      email: fields["email"] as? String ?? "",
      timeZoneID: fields["timeZoneID"] as? String ?? "",
      days: parsed)
  }

  /// SDK-independent fields for transferring an account's availability.
  /// Server timestamps are supplied by the backend adapter.
  /// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-availability-transfer.md.
  public var documentFields: [String: Any] {
    ["userId": userId, "email": email, "timeZoneID": timeZoneID, "days": storedDays]
  }

  private var storedDays: [String: [Int]] {
    Dictionary(
      uniqueKeysWithValues: days.compactMap { date, minutes in
        let valid = Self.storedMinutes(minutes)
        return valid.isEmpty ? nil : (date.isoString, valid)
      })
  }

  private enum CodingKeys: String, CodingKey { case userId, email, timeZoneID, days }

  public init(from decoder: any Decoder) throws {
    let fields = try decoder.container(keyedBy: CodingKeys.self)
    let stored = try fields.decode([String: [Int]].self, forKey: .days)
    var days: [CalendarDate: Set<Int>] = [:]
    for (key, values) in stored {
      guard let date = CalendarDate(isoString: key) else { continue }
      let minutes = Set(Self.storedMinutes(Set(values)))
      if !minutes.isEmpty { days[date] = minutes }
    }
    self.init(
      userId: try fields.decode(String.self, forKey: .userId),
      email: try fields.decode(String.self, forKey: .email),
      timeZoneID: try fields.decode(String.self, forKey: .timeZoneID), days: days)
  }

  public func encode(to encoder: any Encoder) throws {
    var fields = encoder.container(keyedBy: CodingKeys.self)
    try fields.encode(userId, forKey: .userId)
    try fields.encode(email, forKey: .email)
    try fields.encode(timeZoneID, forKey: .timeZoneID)
    try fields.encode(storedDays, forKey: .days)
  }

  /// The Firestore value for one day's marks: sorted, unique, in range.
  public static func storedMinutes(_ minutes: Set<Int>) -> [Int] {
    minutes.filter { (0..<1440).contains($0) }.sorted()
  }

  private static func minute(from value: Any) -> Int? {
    // Firestore returns numbers as NSNumber; `as? Int` succeeds only for exact integers.
    guard let minute = value as? Int, (0..<1440).contains(minute) else { return nil }
    return minute
  }
}
