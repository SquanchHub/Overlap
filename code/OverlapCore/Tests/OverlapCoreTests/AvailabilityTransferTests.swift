import Foundation
import Testing

@testable import OverlapCore

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-availability-transfer.md.
struct AvailabilityTransferTests {
  private let day = CalendarDate(year: 2026, month: 11, day: 9)!

  @Test func accountJSONRoundTripRetainsMetadataAndSeveralDates() throws {
    let record = UserAvailability(
      userId: "me", email: "person@wisc.edu", timeZoneID: "America/Chicago",
      days: [day: [540, 600], day.adding(days: 1): [660]])
    let data = try JSONEncoder().encode(record)
    #expect(try JSONDecoder().decode(UserAvailability.self, from: data) == record)
    let fields = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect((fields["days"] as? [String: [Int]])?[day.isoString] == [540, 600])
  }

  @Test func decodingNormalizesDatesAndMinutesWithoutUIState() throws {
    let data = Data(
      """
      {"userId":"me","email":"a@wisc.edu","timeZoneID":"America/Chicago",
       "days":{"2026-11-09":[600,540,540,-1,1440],"2026-02-30":[540],"2026-11-10":[]}}
      """.utf8)
    let record = try JSONDecoder().decode(UserAvailability.self, from: data)
    #expect(record.days == [day: [540, 600]])
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    #expect(
      try encoder.encode(record)
        == encoder.encode(JSONDecoder().decode(UserAvailability.self, from: encoder.encode(record)))
    )
  }

  @Test func documentFieldsRemainCompatibleWithTheFirestoreParser() throws {
    let record = UserAvailability(
      userId: "me", email: "a@wisc.edu", timeZoneID: "America/Chicago", days: [day: [540, 600]])
    let parsed = try #require(UserAvailability(documentID: "me", fields: record.documentFields))
    #expect(parsed == record)
    #expect(record.documentFields["updatedAt"] == nil)
    #expect(UserAvailability(documentID: "another-user", fields: record.documentFields) == nil)
  }
}
