import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-verification.md.
@MainActor
struct SessionSubmissionTests {
  private actor ResponseGate {
    private(set) var count = 0
    private var response: CheckedContinuation<Void, Never>?
    private var started: CheckedContinuation<Void, Never>?

    func pauseFirstResponse() async {
      count += 1
      guard count == 1 else { return }
      await withCheckedContinuation { continuation in
        response = continuation
        started?.resume()
        started = nil
      }
    }

    func waitUntilPaused() async {
      if response != nil { return }
      await withCheckedContinuation { started = $0 }
    }

    func release() {
      response?.resume()
      response = nil
    }
  }

  private struct DelayedService: SessionService {
    let base: any SessionService
    let gate: ResponseGate

    func sessions(for userID: String) -> AsyncThrowingStream<[Session], Error> {
      base.sessions(for: userID)
    }
    func session(id: String) -> AsyncThrowingStream<Session, Error> { base.session(id: id) }
    func createSession(name: String, grid: GridSpec) async throws -> Session {
      let result = try await base.createSession(name: name, grid: grid)
      await gate.pauseFirstResponse()
      return result
    }
    func joinSession(code: String) async throws -> Session {
      let result = try await base.joinSession(code: code)
      await gate.pauseFirstResponse()
      return result
    }
    func setFinalSlot(
      sessionID: String, slot: Int, onError: @escaping @Sendable @MainActor (Error) -> Void
    ) {
      base.setFinalSlot(sessionID: sessionID, slot: slot, onError: onError)
    }
  }

  private func delayed(_ base: AppServices, gate: ResponseGate) -> AppServices {
    AppServices(
      auth: base.auth, sessions: DelayedService(base: base.sessions, gate: gate),
      connectivity: base.connectivity, availability: base.availability, drafts: base.drafts,
      calendar: base.calendar)
  }

  @Test func createSuppressesConcurrentSubmissions() async throws {
    let gate = ResponseGate()
    let base = AppServices.fake(auth: FakeAuthService(currentUserID: "host"))
    let model = StartSessionViewModel(services: delayed(base, gate: gate), userID: "host")
    model.name = "Study group"
    let submission = Task { await model.createTapped() }
    await gate.waitUntilPaused()
    #expect(model.isLoading)
    #expect(!model.canCreate)
    await model.createTapped()
    #expect(await gate.count == 1)
    await gate.release()
    await submission.value
    #expect(model.createdSession != nil)
    #expect(!model.isLoading)
    var list = base.sessions.sessions(for: "host").makeAsyncIterator()
    #expect(try await list.next()?.count == 1)
  }

  @Test func createDoesNotExposeAnotherAccountsResult() async throws {
    let gate = ResponseGate()
    let auth = FakeAuthService(currentUserID: "host")
    let model = StartSessionViewModel(
      services: delayed(.fake(auth: auth), gate: gate), userID: "host")
    model.name = "Study group"
    let submission = Task { await model.createTapped() }
    await gate.waitUntilPaused()
    try auth.signOut()
    try await auth.signUp(email: "other@example.com", password: "password")
    await gate.release()
    await submission.value
    #expect(model.createdSession == nil)
    #expect(model.name == "Study group")
    #expect(model.errorMessage == String(localized: "start.signInAgain"))
    #expect(!model.isLoading)
  }

  private func joinBase(auth: FakeAuthService) -> AppServices {
    let session = Session(
      id: "shared", name: "Study group", code: "K7MQ2X", hostId: "host",
      participantIds: ["host"], grid: .standard(startDay: .now, timeZone: .current),
      createdAt: .now)
    return .fake(auth: auth, database: FakeSessionDatabase(sessions: [session]))
  }

  @Test func joinSuppressesConcurrentSubmissions() async {
    let gate = ResponseGate()
    let base = joinBase(auth: FakeAuthService(currentUserID: "guest"))
    let model = JoinSessionViewModel(
      services: delayed(base, gate: gate), userID: "guest", initialCode: "k7m-q2x")
    let submission = Task { await model.joinTapped() }
    await gate.waitUntilPaused()
    #expect(model.isLoading)
    #expect(!model.canJoin)
    await model.joinTapped()
    #expect(await gate.count == 1)
    await gate.release()
    await submission.value
    #expect(model.joinedSessionID == "shared")
    #expect(model.joinedSession?.participantIds.count == 2)
    #expect(!model.isLoading)
  }

  @Test func joinDoesNotExposeAnotherAccountsResult() async throws {
    let gate = ResponseGate()
    let auth = FakeAuthService(currentUserID: "guest")
    let model = JoinSessionViewModel(
      services: delayed(joinBase(auth: auth), gate: gate), userID: "guest",
      initialCode: "k7m-q2x")
    let submission = Task { await model.joinTapped() }
    await gate.waitUntilPaused()
    try auth.signOut()
    try await auth.signUp(email: "other@example.com", password: "password")
    await gate.release()
    await submission.value
    #expect(model.joinedSessionID == nil)
    #expect(model.code == "K7M-Q2X")
    #expect(model.errorMessage == String(localized: "join.signInAgain"))
    #expect(!model.isLoading)
  }
}
