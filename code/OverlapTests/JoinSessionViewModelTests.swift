import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-join-session.md.
@MainActor
struct JoinSessionViewModelTests {
  private func fixture(full: Bool = false) -> Session {
    Session(
      id: "shared-session", name: "Study group", code: "K7MQ2X", hostId: "host",
      participantIds: full ? ["host"] + (1..<200).map { "user\($0)" } : ["host"],
      grid: GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-19"), createdAt: Date())
  }

  private func services(full: Bool = false, online: Bool = true) -> AppServices {
    .fake(
      auth: FakeAuthService(currentUserID: "guest"),
      database: FakeSessionDatabase(sessions: [fixture(full: full)]),
      connectivity: FakeConnectivityMonitor(isOnline: online))
  }

  @Test func prefillDoesNotAutomaticallyJoin() async throws {
    let services = services()
    let model = JoinSessionViewModel(services: services, userID: "guest", initialCode: "k7m-q2x")
    #expect(model.code == "K7M-Q2X")
    #expect(model.joinedSessionID == nil)
    var list = services.sessions.sessions(for: "guest").makeAsyncIterator()
    #expect(try await list.next() == [])
  }

  @Test func normalizesCodeAndKeepsOneJoinedResult() async throws {
    let services = services()
    let model = JoinSessionViewModel(services: services, userID: "guest")
    model.code = " k7m-q2x "
    await model.joinTapped()
    #expect(model.code == "K7MQ2X")
    #expect(model.joinedSessionID == "shared-session")
    #expect(model.joinedSession?.participantIds == ["host", "guest"])
    #expect(model.errorMessage == nil)
    #expect(!model.isLoading)
    await model.joinTapped()
    #expect(model.joinedSession?.participantIds.count == 2)
  }

  @Test func reportsMalformedAndUnknownCodes() async {
    let model = JoinSessionViewModel(services: services(), userID: "guest")
    #expect(!model.canJoin)
    for code in ["O0O0O0", "K7MQ2", "K7MQ2XX", "234567"] {
      model.code = code
      await model.joinTapped()
      #expect(model.joinedSessionID == nil)
      #expect(model.errorMessage == String(localized: "join.notFound"))
      #expect(!model.isLoading)
    }
  }

  @Test func retriesAfterOfflineFailure() async {
    let monitor = FakeConnectivityMonitor(isOnline: false)
    let services = AppServices.fake(
      auth: FakeAuthService(currentUserID: "guest"),
      database: FakeSessionDatabase(sessions: [fixture()]), connectivity: monitor)
    let model = JoinSessionViewModel(services: services, userID: "guest", initialCode: "K7MQ2X")
    await model.joinTapped()
    #expect(model.errorMessage == String(localized: "join.offline"))
    #expect(model.joinedSessionID == nil)
    monitor.setOnline(true)
    await model.joinTapped()
    #expect(model.errorMessage == nil)
    #expect(model.joinedSessionID == "shared-session")
  }

  @Test func reportsCapacityLimit() async {
    let model = JoinSessionViewModel(
      services: services(full: true), userID: "guest", initialCode: "K7MQ2X")
    await model.joinTapped()
    #expect(model.errorMessage == String(localized: "join.full"))
    #expect(model.joinedSessionID == nil)
  }

  @Test func rejectsSubmissionForAnotherAccount() async {
    let model = JoinSessionViewModel(
      services: services(), userID: "old-user", initialCode: "K7MQ2X")
    await model.joinTapped()
    #expect(model.errorMessage == String(localized: "join.signInAgain"))
    #expect(model.joinedSessionID == nil)
  }
}
