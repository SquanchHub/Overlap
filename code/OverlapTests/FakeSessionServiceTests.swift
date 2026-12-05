import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
struct FakeSessionServiceTests {
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-19")

  private func service(
    _ uid: String?, database: FakeSessionDatabase = FakeSessionDatabase(), online: Bool = true,
    code: String = "K7MQ2X", availability: FakeAvailabilityDatabase? = nil
  ) -> FakeSessionService {
    FakeSessionService(
      auth: FakeAuthService(currentUserID: uid), database: database,
      connectivity: FakeConnectivityMonitor(isOnline: online), availabilityDatabase: availability,
      codeGenerator: { code })
  }

  @Test func sharedClientsReceiveMembershipUpdates() async throws {
    let database = FakeSessionDatabase()
    let host = service("host", database: database)
    var list = host.sessions(for: "host").makeAsyncIterator()
    #expect(try await list.next() == [])
    let created = try await host.createSession(name: "  Study group  ", grid: grid)
    #expect(created.name == "Study group")
    #expect(created.participantIds == ["host"])
    #expect(try await list.next() == [created])

    var detail = host.session(id: created.id).makeAsyncIterator()
    #expect(try await detail.next() == created)
    let guest = service("guest", database: database)
    let joined = try await guest.joinSession(code: "k7m-q2x")
    #expect(joined.participantIds == ["host", "guest"])
    #expect(try await detail.next() == joined)
    #expect(try await list.next() == [joined])
    let repeated = try await guest.joinSession(code: created.code)
    #expect(repeated == joined)
  }

  @Test func leavingCleansAvailabilityAndDeletingInvalidatesTheCode() async throws {
    let database = FakeSessionDatabase()
    let availability = FakeAvailabilityDatabase()
    let host = service("host", database: database, availability: availability)
    let guest = service("guest", database: database, availability: availability)

    let session = try await host.createSession(name: "Study", grid: grid)
    _ = try await guest.joinSession(code: session.code)
    availability.write(
      Availability(userId: "guest", slots: [1], confirmedAt: Date(), source: .manual),
      sessionID: session.id, pending: false)
    await #expect(throws: SessionError.noAccess) {
      try await guest.removeSession(id: session.id, action: .delete)
    }
    try await guest.removeSession(id: session.id, action: .leave)
    #expect(database.session(id: session.id)?.participantIds == ["host"])
    #expect(availability.records(sessionID: session.id).isEmpty)

    _ = try await guest.joinSession(code: session.code)
    try await host.removeSession(id: session.id, action: .delete)
    #expect(database.session(id: session.id) == nil)
    await #expect(throws: SessionError.notFound) {
      try await guest.joinSession(code: session.code)
    }
  }

  @Test func validatesInputAuthenticationAndConnectivity() async throws {
    await #expect(throws: SessionError.unauthenticated) {
      try await service(nil).createSession(name: "Study", grid: grid)
    }
    await #expect(throws: SessionError.offline) {
      try await service("host", online: false).createSession(name: "Study", grid: grid)
    }
    await #expect(throws: SessionError.invalidInput) {
      try await service("host").createSession(name: " \n ", grid: grid)
    }
    var invalid = grid
    invalid.slotMinutes = 0
    let invalidGrid = invalid
    await #expect(throws: SessionError.invalidInput) {
      try await service("host").createSession(name: "Study", grid: invalidGrid)
    }
    await #expect(throws: SessionError.invalidInput) {
      try await service("guest").joinSession(code: "invalid")
    }
    await #expect(throws: SessionError.notFound) {
      try await service("guest").joinSession(code: "K7MQ2X")
    }
  }

  @Test func collisionLeavesExistingSessionUnchanged() async throws {
    let host = service("host")
    let created = try await host.createSession(name: "First", grid: grid)
    await #expect(throws: SessionError.codeGenerationFailed) {
      try await host.createSession(name: "Second", grid: grid)
    }
    var list = host.sessions(for: "host").makeAsyncIterator()
    #expect(try await list.next() == [created])
  }

  @Test func fullSessionStillAllowsExistingMember() async throws {
    let session = Session(
      id: "full", name: "Group", code: "K7MQ2X", hostId: "host",
      participantIds: ["host"] + (1..<200).map { "user\($0)" }, grid: grid, createdAt: Date())
    let database = FakeSessionDatabase(sessions: [session])
    #expect(
      try await service("host", database: database).joinSession(code: session.code) == session)
    await #expect(throws: SessionError.full) {
      try await service("new", database: database).joinSession(code: session.code)
    }
  }

  @Test func privateStreamsRejectOtherAccounts() async throws {
    let host = service("host")
    let created = try await host.createSession(name: "Study", grid: grid)
    let guest = service("guest", database: host.database)
    var list = guest.sessions(for: "host").makeAsyncIterator()
    await #expect(throws: SessionError.unauthenticated) { try await list.next() }
    var detail = guest.session(id: created.id).makeAsyncIterator()
    await #expect(throws: SessionError.noAccess) { try await detail.next() }
    #expect(host.database.listenerCount == 0)
  }

  @Test func signingOutTerminatesStreamsAndRemovesListeners() async throws {
    let auth = FakeAuthService(currentUserID: "host")
    let database = FakeSessionDatabase()
    let services = AppServices.fake(auth: auth, database: database)
    var list = services.sessions.sessions(for: "host").makeAsyncIterator()
    #expect(try await list.next() == [])
    try auth.signOut()
    await #expect(throws: SessionError.unauthenticated) { try await list.next() }
    // Termination removes the database listener before finishing the stream.
    #expect(database.listenerCount == 0)
  }

  @Test func finalizationRequiresHostAndValidSlot() async throws {
    let host = service("host")
    let created = try await host.createSession(name: "Study", grid: grid)
    let guest = service("guest", database: host.database)
    _ = try await guest.joinSession(code: created.code)
    let error = await withCheckedContinuation { continuation in
      guest.setFinalSlot(sessionID: created.id, slot: 0) { error in
        continuation.resume(returning: error as? SessionError)
      }
    }
    #expect(error == .noAccess)
    let invalid = await withCheckedContinuation { continuation in
      host.setFinalSlot(sessionID: created.id, slot: grid.slotCount) { error in
        continuation.resume(returning: error as? SessionError)
      }
    }
    #expect(invalid == .invalidInput)
    host.setFinalSlot(sessionID: created.id, slot: 0) { _ in Issue.record("Host write failed") }
    var detail = host.session(id: created.id).makeAsyncIterator()
    let finalized = try await detail.next()
    #expect(finalized?.finalSlot == 0)
    #expect(finalized?.finalizedAt != nil)
  }

  @Test func connectivityStartsWithCurrentState() async {
    let monitor = FakeConnectivityMonitor(isOnline: false)
    var updates = monitor.updates().makeAsyncIterator()
    #expect(await updates.next() == false)
    monitor.setOnline(true)
    #expect(await updates.next() == true)
    #expect(monitor.isOnline)
  }

  @Test func cancellingConsumerRemovesDatabaseListener() async {
    let host = service("host")
    let stream = host.sessions(for: "host")
    #expect(host.database.listenerCount == 1)
    let consumer = Task {
      do {
        for try await _ in stream {
          if Task.isCancelled { return }
        }
      } catch {}
    }
    consumer.cancel()
    await consumer.value
    #expect(host.database.listenerCount == 0)
  }
}
