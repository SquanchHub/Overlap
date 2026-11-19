import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.

/// T-21: the fake availability service follows the same access rules as Firestore, and draft
/// stores keep one draft per account and session. See design.md §4.2 and §4.6.
struct SessionAvailabilityServiceTests {
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-23")

  private func service(
    _ uid: String?, sessions: FakeSessionDatabase, database: FakeAvailabilityDatabase,
    online: Bool = true
  ) -> FakeAvailabilityService {
    FakeAvailabilityService(
      auth: FakeAuthService(currentUserID: uid), sessions: sessions, database: database,
      connectivity: FakeConnectivityMonitor(isOnline: online))
  }

  private func sessions() -> FakeSessionDatabase {
    FakeSessionDatabase(sessions: [
      Session(
        id: "s1", name: "Study", code: "K7MQ2X", hostId: "host", participantIds: ["host", "guest"],
        grid: grid, createdAt: Date())
    ])
  }

  @Test func participantsSeeEveryConfirmAndTheirOwnPendingWrite() async throws {
    let sessions = sessions()
    let database = FakeAvailabilityDatabase()
    var updates = service("host", sessions: sessions, database: database)
      .availability(sessionID: "s1").makeAsyncIterator()
    #expect(try await updates.next()?.availabilities == [])

    try service("guest", sessions: sessions, database: database)
      .confirm(sessionID: "s1", slots: [4, 2], source: .calendar, onError: { _ in })
    let afterGuest = try #require(try await updates.next())
    #expect(afterGuest.availabilities.map(\.userId) == ["guest"])
    #expect(afterGuest.availabilities.first?.slots == [2, 4])
    #expect(afterGuest.availabilities.first?.source == .calendar)
    #expect(!afterGuest.ownHasPendingWrites)

    try service("host", sessions: sessions, database: database, online: false)
      .confirm(sessionID: "s1", slots: [1], source: .manual, onError: { _ in })
    let afterHost = try #require(try await updates.next())
    #expect(afterHost.availabilities.map(\.userId) == ["guest", "host"])
    #expect(afterHost.ownHasPendingWrites)

    database.acknowledgePendingWrites()
    #expect(try await updates.next()?.ownHasPendingWrites == false)
  }

  @Test func nonParticipantsAndSignedOutUsersCannotRead() async {
    let sessions = sessions()
    let database = FakeAvailabilityDatabase()
    var stranger = service("stranger", sessions: sessions, database: database)
      .availability(sessionID: "s1").makeAsyncIterator()
    await #expect(throws: SessionError.noAccess) { try await stranger.next() }
    var signedOut = service(nil, sessions: sessions, database: database)
      .availability(sessionID: "s1").makeAsyncIterator()
    await #expect(throws: SessionError.unauthenticated) { try await signedOut.next() }
    var missing = service("host", sessions: sessions, database: database)
      .availability(sessionID: "missing").makeAsyncIterator()
    await #expect(throws: SessionError.notFound) { try await missing.next() }
  }

  @Test func confirmChecksTheUserInputAndMembership() async throws {
    let sessions = sessions()
    let database = FakeAvailabilityDatabase()
    #expect(throws: SessionError.unauthenticated) {
      try service(nil, sessions: sessions, database: database)
        .confirm(sessionID: "s1", slots: [1], source: .manual, onError: { _ in })
    }
    #expect(throws: SessionError.invalidInput) {
      try service("host", sessions: sessions, database: database)
        .confirm(sessionID: "s1", slots: Set(0..<1345), source: .manual, onError: { _ in })
    }

    // Like the server, membership is checked when the write arrives and reported by onError.
    let rejected = AsyncStream<Error>.makeStream()
    try service("stranger", sessions: sessions, database: database)
      .confirm(sessionID: "s1", slots: [1], source: .manual) { error in
        rejected.continuation.yield(error)
      }
    var errors = rejected.stream.makeAsyncIterator()
    #expect(await errors.next() as? SessionError == .noAccess)
    #expect(database.records(sessionID: "s1").isEmpty)

    // Negative slots are dropped.
    try service("host", sessions: sessions, database: database)
      .confirm(sessionID: "s1", slots: [-3, 5], source: .manual, onError: { _ in })
    #expect(database.records(sessionID: "s1").first?.slots == [5])
  }

  @Test func cancellingAStreamRemovesItsListener() async {
    let sessions = sessions()
    let database = FakeAvailabilityDatabase()
    let task = Task {
      for try await _ in service("host", sessions: sessions, database: database)
        .availability(sessionID: "s1")
      {}
    }
    for _ in 0..<200 where database.listenerCount == 0 {
      try? await Task.sleep(for: .milliseconds(5))
    }
    #expect(database.listenerCount == 1)
    task.cancel()
    for _ in 0..<200 where database.listenerCount > 0 {
      try? await Task.sleep(for: .milliseconds(5))
    }
    #expect(database.listenerCount == 0)
  }

  // MARK: Draft stores

  @Test func userDefaultsDraftsRoundTripPerAccountAndSession() throws {
    let suite = "t21-drafts-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = UserDefaultsDraftStore(defaults: defaults)

    #expect(store.load(sessionID: "s1", userID: "a") == nil)
    store.save([9, 2], sessionID: "s1", userID: "a")
    store.save([], sessionID: "s2", userID: "a")
    #expect(store.load(sessionID: "s1", userID: "a") == [2, 9])
    #expect(store.load(sessionID: "s2", userID: "a") == [])  // an empty draft is still a draft
    #expect(store.load(sessionID: "s1", userID: "b") == nil)
    #expect(UserDefaultsDraftStore.key(sessionID: "s1", userID: "a") == "draft.a.s1")

    // Survives a new store on the same defaults, like a relaunch.
    #expect(
      UserDefaultsDraftStore(defaults: defaults).load(sessionID: "s1", userID: "a") == [2, 9])

    store.clear(sessionID: "s1", userID: "a")
    #expect(store.load(sessionID: "s1", userID: "a") == nil)
    #expect(store.load(sessionID: "s2", userID: "a") == [])
  }

  @Test func corruptDraftDataLoadsAsNoDraft() throws {
    let suite = "t21-drafts-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set(Data("not json".utf8), forKey: "draft.a.s1")
    #expect(UserDefaultsDraftStore(defaults: defaults).load(sessionID: "s1", userID: "a") == nil)
  }

  @Test func inMemoryDraftsMatchTheUserDefaultsBehavior() {
    let store = InMemoryDraftStore()
    store.save([3], sessionID: "s1", userID: "a")
    #expect(store.load(sessionID: "s1", userID: "a") == [3])
    #expect(store.load(sessionID: "s1", userID: "b") == nil)
    store.clear(sessionID: "s1", userID: "a")
    #expect(store.load(sessionID: "s1", userID: "a") == nil)
  }
}
