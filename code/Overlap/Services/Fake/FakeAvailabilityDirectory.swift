import Foundation
import OverlapCore

/// Sample accounts for the Compare screen when Firebase isn't available, and for UI tests.
///
/// Marks start today, so the demo always has upcoming overlap: Alex and Sam overlap 11 AM to
/// 1 PM for five days, Jordan joins them at noon on two of those days, and Riley has an
/// account but no marks.
struct FakeAvailabilityDirectory: AvailabilityDirectory {
  var records: [UserAvailability]

  init(records: [UserAvailability]? = nil, today: Date = .now, timeZone: TimeZone = .current) {
    self.records =
      records ?? Self.sample(today: CalendarDate(today, in: timeZone), timeZone: timeZone)
  }

  func allAvailability() -> AsyncThrowingStream<[UserAvailability], Error> {
    let records = records
    return AsyncThrowingStream { continuation in
      continuation.yield(records)
      continuation.finish()
    }
  }

  static func sample(today: CalendarDate, timeZone: TimeZone) -> [UserAvailability] {
    func days(_ offsets: [Int], _ minutes: [Int]) -> [CalendarDate: Set<Int>] {
      Dictionary(uniqueKeysWithValues: offsets.map { (today.adding(days: $0), Set(minutes)) })
    }
    let zone = timeZone.identifier
    return [
      UserAvailability(
        userId: "fake-alex", email: "alex@wisc.edu", timeZoneID: zone,
        days: days(Array(0..<5), [540, 600, 660, 720])),
      UserAvailability(
        userId: "fake-sam", email: "sam@wisc.edu", timeZoneID: zone,
        days: days(Array(0..<5), [660, 720, 780, 840, 900])),
      UserAvailability(
        userId: "fake-jordan", email: "jordan@wisc.edu", timeZoneID: zone,
        days: days([1, 3], [720, 780])),
      UserAvailability(userId: "fake-riley", email: "riley@wisc.edu", timeZoneID: zone),
    ]
  }
}
