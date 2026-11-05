import Foundation

/// A day on the wall calendar (year, month, day), independent of any time zone.
///
/// Supported years are 1900...2100, all in the Gregorian calendar.
/// Encodes as a single `"yyyy-MM-dd"` string.
public struct CalendarDate: Hashable, Comparable, Codable, Sendable {
  public static let supportedYears = 1900...2100

  public let year: Int
  public let month: Int
  public let day: Int

  /// Returns nil for dates that don't exist or fall outside `supportedYears`.
  public init?(year: Int, month: Int, day: Int) {
    guard Self.supportedYears.contains(year), (1...12).contains(month),
      (1...Self.daysIn(month: month, year: year)).contains(day)
    else { return nil }
    self.year = year
    self.month = month
    self.day = day
  }

  /// The civil date of `instant` on a wall clock in `timeZone`.
  public init(_ instant: Date, in timeZone: TimeZone) {
    let parts = Self.calendar(in: timeZone).dateComponents([.year, .month, .day], from: instant)
    guard let year = parts.year, let month = parts.month, let day = parts.day,
      let date = CalendarDate(year: year, month: month, day: day)
    else { preconditionFailure("\(instant) is outside the supported years") }
    self = date
  }

  /// Parses exactly `dddd-dd-dd` with ASCII digits; anything else is nil.
  public init?(isoString: String) {
    let bytes = Array(isoString.utf8)
    guard bytes.count == 10, bytes[4] == UInt8(ascii: "-"), bytes[7] == UInt8(ascii: "-") else {
      return nil
    }
    func number(_ range: Range<Int>) -> Int? {
      var value = 0
      for byte in bytes[range] {
        guard (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) else { return nil }
        value = value * 10 + Int(byte - UInt8(ascii: "0"))
      }
      return value
    }
    guard let year = number(0..<4), let month = number(5..<7), let day = number(8..<10) else {
      return nil
    }
    self.init(year: year, month: month, day: day)
  }

  public var isoString: String {
    func pad(_ value: Int, _ width: Int) -> String {
      let text = String(value)
      return String(repeating: "0", count: max(0, width - text.count)) + text
    }
    return "\(pad(year, 4))-\(pad(month, 2))-\(pad(day, 2))"
  }

  /// 1 is Sunday through 7 is Saturday, matching `Calendar.firstWeekday`.
  public var weekday: Int {
    // Day 0 (1970-01-01) was a Thursday.
    (((daysSinceEpoch + 4) % 7) + 7) % 7 + 1
  }

  /// Moves by whole calendar days. The result must stay inside `supportedYears`.
  public func adding(days: Int) -> CalendarDate {
    guard let date = Self(daysSinceEpoch: daysSinceEpoch + days) else {
      preconditionFailure("\(isoString) + \(days) days is outside the supported years")
    }
    return date
  }

  /// The instant this day's wall clock shows `minuteOfDay` in `timeZone`.
  /// Nil when `minuteOfDay` is outside `0..<1440`. On a day where the wall clock skips
  /// that minute, Foundation picks the next valid instant.
  public func instant(minuteOfDay: Int, in timeZone: TimeZone) -> Date? {
    guard (0..<1440).contains(minuteOfDay) else { return nil }
    let parts = DateComponents(
      year: year, month: month, day: day, hour: minuteOfDay / 60, minute: minuteOfDay % 60)
    return Self.calendar(in: timeZone).date(from: parts)
  }

  public static func < (lhs: CalendarDate, rhs: CalendarDate) -> Bool {
    (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    let text = try container.decode(String.self)
    guard let date = CalendarDate(isoString: text) else {
      throw DecodingError.dataCorruptedError(
        in: container, debugDescription: "Expected a yyyy-MM-dd date, got \(text)")
    }
    self = date
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(isoString)
  }
}

extension CalendarDate {
  static func isLeap(_ year: Int) -> Bool {
    year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
  }

  static func daysIn(month: Int, year: Int) -> Int {
    switch month {
    case 2: isLeap(year) ? 29 : 28
    case 4, 6, 9, 11: 30
    default: 31
    }
  }

  static func calendar(in timeZone: TimeZone) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar
  }

  // Civil-day arithmetic from Howard Hinnant's "chrono-Compatible Low-Level Date Algorithms".

  var daysSinceEpoch: Int {
    let y = month <= 2 ? year - 1 : year
    let era = (y >= 0 ? y : y - 399) / 400
    let yearOfEra = y - era * 400
    let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
    let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
    return era * 146_097 + dayOfEra - 719_468
  }

  init?(daysSinceEpoch: Int) {
    let z = daysSinceEpoch + 719_468
    let era = (z >= 0 ? z : z - 146_096) / 146_097
    let dayOfEra = z - era * 146_097
    let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
    let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
    let shiftedMonth = (5 * dayOfYear + 2) / 153
    let day = dayOfYear - (153 * shiftedMonth + 2) / 5 + 1
    let month = shiftedMonth < 10 ? shiftedMonth + 3 : shiftedMonth - 9
    let year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0)
    self.init(year: year, month: month, day: day)
  }
}
