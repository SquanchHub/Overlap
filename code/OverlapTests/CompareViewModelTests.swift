import Foundation
import OverlapCore
import Testing

@testable import Overlap

/// T-17: the Compare screen's state, using in-memory directories. See design.md §2.6 and §5.3.
@MainActor
struct CompareViewModelTests {
  private let chicago = TimeZone(identifier: "America/Chicago")!
  /// Monday, November 9, 2026, 8:00 AM in Chicago, before every hourly slot.
  private let now = ISO8601DateFormatter().date(from: "2026-11-09T14:00:00Z")!
  private var monday: CalendarDate { CalendarDate(year: 2026, month: 11, day: 9)! }

  private func record(_ id: String, _ days: [CalendarDate: Set<Int>]) -> UserAvailability {
    UserAvailability(
      userId: id, email: "\(id)@wisc.edu", timeZoneID: chicago.identifier, days: days)
  }

  private func loaded(_ records: [UserAvailability], me: String = "me") async -> CompareViewModel {
    let viewModel = CompareViewModel(
      directory: FakeAvailabilityDirectory(records: records), currentUserID: me, now: now,
      timeZone: chicago)
    await viewModel.start()
    return viewModel
  }

  @Test func selectsEveryoneOnFirstLoadWithYouFirst() async {
    let viewModel = await loaded([record("zed", [:]), record("me", [:]), record("amy", [:])])
    #expect(viewModel.loadState == .loaded)
    #expect(viewModel.people.map(\.id) == ["me", "amy", "zed"])
    #expect(viewModel.people[0].isYou)
    #expect(viewModel.selectedIDs == ["me", "amy", "zed"])
  }

  /// The task's example: three people, two free at 2 PM.
  @Test func rowsCountWhoIsFree() async {
    let viewModel = await loaded([
      record("me", [monday: [840]]), record("amy", [monday: [840, 900]]), record("zed", [:]),
    ])
    let twoPM = viewModel.rows.first { $0.overlap.minuteOfDay == 840 }
    #expect(twoPM?.overlap.freeCount == 2)
    #expect(twoPM?.overlap.totalCount == 3)
    #expect(twoPM?.overlap.level == .partial)
    #expect(twoPM?.freeLabels.count == 2)
    #expect(twoPM?.isPast == false)
  }

  @Test func deselectingChangesTheTotalAndLevel() async {
    let viewModel = await loaded([
      record("me", [monday: [840]]), record("amy", [monday: [840]]), record("zed", [:]),
    ])
    viewModel.toggle(personID: "zed")
    #expect(viewModel.selectedIDs == ["me", "amy"])
    let twoPM = viewModel.rows.first { $0.overlap.minuteOfDay == 840 }
    #expect(twoPM?.overlap.level == .full)
    #expect(viewModel.badge(for: monday) == .overlap(count: 1))
    viewModel.toggle(personID: "zed")
    #expect(viewModel.selectedIDs == ["me", "amy", "zed"])
    #expect(viewModel.badge(for: monday) == .none)
  }

  @Test func unknownPeopleCantBeSelected() async {
    let viewModel = await loaded([record("me", [:])])
    viewModel.toggle(personID: "stranger")
    #expect(viewModel.selectedIDs == ["me"])
  }

  @Test func reportsSelectedPeopleWithoutMarks() async {
    let viewModel = await loaded([record("me", [monday: [540]]), record("amy", [:])])
    #expect(viewModel.unmarkedSelection.map(\.id) == ["amy"])
    viewModel.toggle(personID: "amy")
    #expect(viewModel.unmarkedSelection.isEmpty)
  }

  /// T-29: the note for yourself reads "You haven't …, so you count", not "You hasn't …".
  @Test func noMarksNoteUsesYouForYourself() async {
    let viewModel = await loaded([record("me", [:]), record("amy", [:])])
    #expect(
      viewModel.noMarksNote(for: viewModel.people[0])
        == "You haven't marked any times yet, so you count as not free.")
    #expect(
      viewModel.noMarksNote(for: viewModel.people[1])
        == "amy@wisc.edu hasn't marked any times yet, so they count as not free.")
  }

  @Test func emptyDirectoryLoadsWithNoPeople() async {
    let viewModel = await loaded([])
    #expect(viewModel.loadState == .loaded)
    #expect(viewModel.people.isEmpty)
    #expect(viewModel.rows.allSatisfy { $0.overlap.level == .none })
  }

  @Test func failedStreamShowsTheErrorAndRetryReloads() async {
    let viewModel = CompareViewModel(
      directory: FailingDirectory(), currentUserID: "me", now: now, timeZone: chicago)
    await viewModel.start()
    #expect(viewModel.loadState == .failed)
    viewModel.retryTapped()
    #expect(viewModel.loadState == .loading)
    #expect(viewModel.attempt == 1)
  }

  @Test func pastHoursAreFlagged() async {
    let viewModel = CompareViewModel(
      directory: FakeAvailabilityDirectory(records: [record("me", [monday: [540]])]),
      currentUserID: "me", now: now.addingTimeInterval(2 * 3600), timeZone: chicago)
    await viewModel.start()
    #expect(viewModel.rows.first?.isPast == true)  // 9 AM has started by 10 AM
    #expect(viewModel.rows.last?.isPast == false)
  }
}

private struct FailingDirectory: AvailabilityDirectory {
  struct Failure: Error {}
  func allAvailability() -> AsyncThrowingStream<[UserAvailability], Error> {
    AsyncThrowingStream { $0.finish(throwing: Failure()) }
  }
}
