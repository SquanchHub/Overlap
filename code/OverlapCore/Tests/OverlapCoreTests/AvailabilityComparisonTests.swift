// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-05-arsalan-ahmad-t17-availability.md.
import Testing

@testable import OverlapCore

struct AvailabilityComparisonTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 9)!
  private let tuesday = CalendarDate(year: 2026, month: 11, day: 10)!

  private func record(_ id: String, _ days: [CalendarDate: Set<Int>]) -> UserAvailability {
    UserAvailability(
      userId: id, email: "\(id)@wisc.edu", timeZoneID: "America/Chicago", days: days)
  }

  private func records(_ list: UserAvailability...) -> [String: UserAvailability] {
    Dictionary(uniqueKeysWithValues: list.map { ($0.userId, $0) })
  }

  @Test func levelBuckets() {
    #expect(AvailabilityComparison.level(freeCount: 0, totalCount: 3) == .none)
    #expect(AvailabilityComparison.level(freeCount: 1, totalCount: 3) == .partial)
    #expect(AvailabilityComparison.level(freeCount: 2, totalCount: 3) == .partial)
    #expect(AvailabilityComparison.level(freeCount: 3, totalCount: 3) == .full)
    #expect(AvailabilityComparison.level(freeCount: 1, totalCount: 1) == .full)
    #expect(AvailabilityComparison.level(freeCount: 0, totalCount: 0) == .none)
  }

  /// The example from the T-17 task: three people, two free at Monday 2 PM.
  @Test func twoOfThreeFree() {
    let all = records(
      record("a", [monday: [840]]), record("b", [monday: [840, 900]]), record("c", [monday: [900]]))
    let result = AvailabilityComparison.compare(
      day: monday, minutes: [840], userIDs: ["a", "b", "c"], records: all)
    #expect(result.count == 1)
    #expect(result[0].freeUserIDs == ["a", "b"])
    #expect(result[0].freeCount == 2)
    #expect(result[0].totalCount == 3)
    #expect(result[0].level == .partial)
  }

  @Test func resultsFollowTheMinutesOrder() {
    let all = records(record("a", [monday: [540, 600]]), record("b", [monday: [600]]))
    let result = AvailabilityComparison.compare(
      day: monday, minutes: [540, 600, 660], userIDs: ["a", "b"], records: all)
    #expect(result.map(\.minuteOfDay) == [540, 600, 660])
    #expect(result.map(\.level) == [.partial, .full, .none])
    #expect(result.map(\.freeCount) == [1, 2, 0])
  }

  @Test func onlyTheSameDayMatches() {
    let all = records(record("a", [monday: [540]]), record("b", [tuesday: [540]]))
    let result = AvailabilityComparison.compare(
      day: monday, minutes: [540], userIDs: ["a", "b"], records: all)
    #expect(result[0].freeUserIDs == ["a"])
    #expect(result[0].level == .partial)
  }

  @Test func missingRecordCountsAsNotFree() {
    let all = records(record("a", [monday: [540]]))
    let result = AvailabilityComparison.compare(
      day: monday, minutes: [540], userIDs: ["a", "nobody"], records: all)
    #expect(result[0].freeCount == 1)
    #expect(result[0].totalCount == 2)
    #expect(result[0].level == .partial)
  }

  @Test func emptyRecordCountsAsNotFree() {
    let all = records(record("a", [monday: [540]]), record("b", [:]))
    let result = AvailabilityComparison.compare(
      day: monday, minutes: [540], userIDs: ["a", "b"], records: all)
    #expect(result[0].freeUserIDs == ["a"])
    #expect(result[0].totalCount == 2)
  }

  @Test func unselectedRecordsAndDuplicatesAreIgnored() {
    let all = records(record("a", [monday: [540]]), record("b", [monday: [540]]))
    let result = AvailabilityComparison.compare(
      day: monday, minutes: [540], userIDs: ["a", "a"], records: all)
    #expect(result[0].freeUserIDs == ["a"])
    #expect(result[0].totalCount == 1)
    #expect(result[0].level == .full)
  }

  @Test func nobodySelectedMeansNoOverlap() {
    let all = records(record("a", [monday: [540]]))
    let result = AvailabilityComparison.compare(
      day: monday, minutes: [540], userIDs: [], records: all)
    #expect(result[0].totalCount == 0)
    #expect(result[0].level == .none)
  }

  @Test func fullOverlapCountCountsOnlySlotsEveryoneShares() {
    let all = records(
      record("a", [monday: [540, 600, 660]]), record("b", [monday: [600, 660, 720]]))
    let count = AvailabilityComparison.fullOverlapCount(
      day: monday, minutes: CalendarSlots.hourlyNineToNine, userIDs: ["a", "b"], records: all)
    #expect(count == 2)
  }
}
