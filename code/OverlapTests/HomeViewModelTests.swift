import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-final-time-banner.md.

/// T-22: Home's Upcoming Events come from the session service, not from the phone (design.md
/// §2.2 Home, §3, §4.9).
@MainActor
struct HomeViewModelTests {
  /// Thursday, Nov 19 2026, noon in Chicago.
  private let now = Date(timeIntervalSince1970: 1_795_111_200)

  private func session(
    _ id: String, start: String, members: [String] = ["me"], createdAt: Double = 0,
    finalSlot: Int? = nil
  ) -> Session {
    Session(
      id: id, name: "Event \(id)", code: "CODE\(id.uppercased())", hostId: members[0],
      participantIds: members, grid: GridSpec(timeZoneID: "America/Chicago", startDate: start),
      createdAt: Date(timeIntervalSince1970: createdAt), finalSlot: finalSlot)
  }

  private func waitUntil(
    _ condition: @MainActor () -> Bool, sourceLocation: SourceLocation = #_sourceLocation
  ) async {
    for _ in 0..<500 {
      if condition() { return }
      try? await Task.sleep(for: .milliseconds(5))
    }
    Issue.record("Timed out waiting for the condition", sourceLocation: sourceLocation)
  }

  @Test func listsOnlyYourUpcomingSessionsSortedByStartDate() async {
    let database = FakeSessionDatabase(sessions: [
      session("later", start: "2026-11-30"),
      session("past", start: "2026-11-01"),
      session("current", start: "2026-11-16"),
      session("other", start: "2026-11-23", members: ["someone"]),
      session("soon-b", start: "2026-11-23", createdAt: 20),
      session("soon-a", start: "2026-11-23", createdAt: 10),
    ])
    let services = AppServices.fake(auth: FakeAuthService(currentUserID: "me"), database: database)
    let viewModel = HomeViewModel(userID: "me", services: services, now: { now })
    #expect(viewModel.isLoading)
    let task = Task { await viewModel.start() }
    defer { task.cancel() }

    await waitUntil { !viewModel.isLoading }
    #expect(viewModel.sessions.map(\.id) == ["current", "soon-a", "soon-b", "later"])
    #expect(viewModel.errorMessage == nil)
  }

  @Test func showsASessionAsSoonAsYouJoinIt() async throws {
    let database = FakeSessionDatabase(sessions: [
      session("theirs", start: "2026-11-23", members: ["host"])
    ])
    let services = AppServices.fake(auth: FakeAuthService(currentUserID: "me"), database: database)
    let viewModel = HomeViewModel(userID: "me", services: services, now: { now })
    let task = Task { await viewModel.start() }
    defer { task.cancel() }

    await waitUntil { !viewModel.isLoading }
    #expect(viewModel.sessions.isEmpty)

    _ = try database.join(code: "CODETHEIRS", userID: "me")
    await waitUntil { viewModel.sessions.map(\.id) == ["theirs"] }
  }

  @Test func followsConnectivity() async {
    let connectivity = FakeConnectivityMonitor(isOnline: false)
    let services = AppServices.fake(
      auth: FakeAuthService(currentUserID: "me"), connectivity: connectivity)
    let viewModel = HomeViewModel(userID: "me", services: services, now: { now })
    #expect(!viewModel.isOnline)
    let task = Task { await viewModel.start() }
    defer { task.cancel() }

    connectivity.setOnline(true)
    await waitUntil { viewModel.isOnline }
    connectivity.setOnline(false)
    await waitUntil { !viewModel.isOnline }
  }

  @Test func reportsAFailedListWithoutHidingTheButtons() async {
    // Signed in as someone else: the service refuses another account's list.
    let services = AppServices.fake(auth: FakeAuthService(currentUserID: "other"))
    let viewModel = HomeViewModel(userID: "me", services: services, now: { now })
    let task = Task { await viewModel.start() }
    defer { task.cancel() }

    await waitUntil { viewModel.errorMessage != nil }
    #expect(!viewModel.isLoading)
    #expect(viewModel.sessions.isEmpty)
  }

  @Test func finalTimeChangesReachHomeForAnotherParticipant() async throws {
    let item = session("shared", start: "2026-11-23", members: ["host", "guest"])
    let database = FakeSessionDatabase(sessions: [item])
    let services = AppServices.fake(
      auth: FakeAuthService(currentUserID: "guest"), database: database)
    let viewModel = HomeViewModel(userID: "guest", services: services, now: { now })
    let task = Task { await viewModel.start() }
    defer { task.cancel() }
    await waitUntil { !viewModel.isLoading }
    #expect(viewModel.sessions.first?.finalSlot == nil)
    try database.finalize(id: item.id, slot: 30, userID: "host")
    await waitUntil { viewModel.sessions.first?.finalSlot == 30 }
    #expect(HomeRowText(session: viewModel.sessions[0]).finalTime != nil)
    try database.finalize(id: item.id, slot: 31, userID: "host")
    await waitUntil { viewModel.sessions.first?.finalSlot == 31 }
  }

  // MARK: Row text

  @Test func rowShowsTheDateRangeInTheSessionsTimeZone() {
    let row = HomeRowText(
      session: session("a", start: "2026-11-23"), locale: Locale(identifier: "en_US"))
    #expect(row.dateRange == "Nov 23 – Nov 29")
    #expect(row.finalTime == nil)
  }

  @Test func rowShowsTheFinalTime() {
    // Slot 30 is Tuesday's 9:00 AM (28 half-hour slots a day from 8:00 AM).
    let row = HomeRowText(
      session: session("a", start: "2026-11-23", finalSlot: 30), locale: Locale(identifier: "en_US")
    )
    #expect(
      row.finalTime?.replacingOccurrences(of: "\u{202F}", with: " ") == "Tue, Nov 24 at 9:00 AM")
  }
}
