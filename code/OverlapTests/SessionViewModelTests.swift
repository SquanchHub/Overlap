import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md
// and docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md.

// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-pick-time.md.

/// T-21 and T-26: the Session screen's state, with the in-memory fakes from T-20 and T-21.
/// See design.md §3 and the ViewModels row of §5.3.
@MainActor
struct SessionViewModelTests {
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-23")

  /// One session with three participants, shared by every client in a test.
  private final class World: Sendable {
    let sessions: FakeSessionDatabase
    let availability = FakeAvailabilityDatabase()

    init(grid: GridSpec) {
      sessions = FakeSessionDatabase(sessions: [
        Session(
          id: "s1", name: "Study group", code: "K7MQ2X", hostId: "host",
          participantIds: ["host", "guest", "third"], grid: grid, createdAt: Date())
      ])
    }
  }

  private func services(
    _ uid: String, _ world: World, drafts: any DraftStore = InMemoryDraftStore(),
    connectivity: FakeConnectivityMonitor = FakeConnectivityMonitor()
  ) -> AppServices {
    AppServices.fake(
      auth: FakeAuthService(currentUserID: uid), database: world.sessions,
      connectivity: connectivity, availabilityDatabase: world.availability, drafts: drafts)
  }

  /// Starts the ViewModel's listeners; cancel the returned task at the end of the test.
  private func started(_ viewModel: SessionViewModel) -> Task<Void, Never> {
    Task { await viewModel.start() }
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

  private func confirmDirectly(_ uid: String, _ slots: Set<Int>, _ world: World) throws {
    try services(uid, world).availability.confirm(
      sessionID: "s1", slots: slots, source: .manual, onError: { _ in })
  }

  @Test func hostPickWaitsForConfirmationAndUpdatesOtherParticipants() async {
    let world = World(grid: grid)
    let date = grid.interval(of: 0).start.addingTimeInterval(-60)
    let host = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world), now: { date })
    let guest = SessionViewModel(
      sessionID: "s1", userID: "guest", services: services("guest", world), now: { date })
    let a = started(host)
    let b = started(guest)
    defer {
      a.cancel()
      b.cancel()
    }
    await waitUntil { host.loadState == .loaded && guest.loadState == .loaded }
    host.mode = .group
    host.cellTapped(slot: 0)
    #expect(host.pendingFinalSlot == 0)
    #expect(host.session?.finalSlot == nil)
    #expect(host.draft.isEmpty)
    host.cancelFinalSlot()
    host.confirmFinalSlot()
    #expect(host.session?.finalSlot == nil)
    host.pickTapped(slot: 0)
    host.confirmFinalSlot()
    await waitUntil { guest.session?.finalSlot == 0 }
    #expect(host.pendingFinalSlot == nil)
    host.pickTapped(slot: 2)
    host.confirmFinalSlot()
    await waitUntil { guest.session?.finalSlot == 2 }
  }

  @Test func guestsPastAndOutOfRangeSlotsCannotBePicked() async {
    let world = World(grid: grid)
    let date = grid.interval(of: 0).start
    let host = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world), now: { date })
    let guest = SessionViewModel(
      sessionID: "s1", userID: "guest", services: services("guest", world), now: { date })
    let a = started(host)
    let b = started(guest)
    defer {
      a.cancel()
      b.cancel()
    }
    await waitUntil { host.loadState == .loaded && guest.loadState == .loaded }
    for slot in [-1, 0, grid.slotCount] { host.pickTapped(slot: slot) }
    guest.pickTapped(slot: 1)
    #expect(host.pendingFinalSlot == nil)
    #expect(guest.pendingFinalSlot == nil)
    #expect(!guest.canPick(slot: 1))
    #expect(host.canPick(slot: 1))
  }

  @Test func finalConfirmationRechecksAccountAndClock() async throws {
    let world = World(grid: grid)
    let clock = FinalSelectionClock(grid.interval(of: 0).start.addingTimeInterval(-60))
    let auth = FakeAuthService(currentUserID: "host")
    let base = AppServices.fake(
      auth: auth, database: world.sessions, availabilityDatabase: world.availability)
    let model = SessionViewModel(
      sessionID: "s1", userID: "host", services: base, now: { clock.read() })
    let task = started(model)
    defer { task.cancel() }
    await waitUntil { model.loadState == .loaded }
    model.pickTapped(slot: 0)
    clock.set(grid.interval(of: 0).start)
    model.confirmFinalSlot()
    #expect(model.session?.finalSlot == nil)
    model.pickTapped(slot: 1)
    try auth.signOut()
    model.confirmFinalSlot()
    #expect(model.pendingFinalSlot == nil)
    #expect(model.session?.finalSlot == nil)
  }

  @Test func rejectedFinalWriteShowsAnErrorAndCanBeRetried() async {
    let world = World(grid: grid)
    let date = grid.interval(of: 0).start.addingTimeInterval(-60)
    let base = services("host", world)
    let writes = FinalWriteService(base: base.sessions)
    let custom = AppServices(
      auth: base.auth, sessions: writes, connectivity: base.connectivity,
      availability: base.availability, drafts: base.drafts, calendar: base.calendar)
    let model = SessionViewModel(sessionID: "s1", userID: "host", services: custom, now: { date })
    let task = started(model)
    defer { task.cancel() }
    await waitUntil { model.loadState == .loaded }
    model.pickTapped(slot: 0)
    model.confirmFinalSlot()
    await waitUntil { model.errorMessage != nil }
    #expect(model.session?.finalSlot == nil)
    writes.allowWrites()
    model.pickTapped(slot: 0)
    model.confirmFinalSlot()
    await waitUntil { model.session?.finalSlot == 0 }
    #expect(model.errorMessage == nil)
  }

  // MARK: Loading

  @Test func waitsForBothFirstSnapshotsBeforeBuildingTheDraft() async {
    let world = World(grid: grid)
    let manual = ManualAvailabilityService()
    let base = services("host", world)
    let custom = AppServices(
      auth: base.auth, sessions: base.sessions, connectivity: base.connectivity,
      availability: manual, drafts: base.drafts, calendar: base.calendar)
    let viewModel = SessionViewModel(sessionID: "s1", userID: "host", services: custom)
    let task = started(viewModel)
    defer { task.cancel() }

    await waitUntil { viewModel.session != nil }
    #expect(viewModel.loadState == .loading)

    manual.send(
      AvailabilitySnapshot(
        availabilities: [
          Availability(userId: "host", slots: [4], confirmedAt: Date(), source: .manual)
        ],
        ownHasPendingWrites: false))
    await waitUntil { viewModel.loadState == .loaded }
    #expect(viewModel.draft == [4])
    #expect(viewModel.confirmed == [4])
  }

  @Test func firstVisitStartsInMyTimesWithAnEmptyDraft() async {
    let world = World(grid: grid)
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "guest", services: services("guest", world))
    let task = started(viewModel)
    defer { task.cancel() }

    await waitUntil { viewModel.loadState == .loaded }
    #expect(viewModel.mode == .mine)
    #expect(viewModel.draft.isEmpty)
    #expect(viewModel.confirmed == nil)
    #expect(viewModel.syncStatus == .notConfirmed)
    #expect(viewModel.canConfirm)  // an empty confirm is allowed
    #expect(viewModel.group.participantCount == 3)
    #expect(viewModel.group.counts.count == 196)
    #expect(!viewModel.isHost)
  }

  @Test func returningAfterConfirmingStartsInGroupMode() async throws {
    let world = World(grid: grid)
    try confirmDirectly("host", [3, 1], world)
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world))
    let task = started(viewModel)
    defer { task.cancel() }

    await waitUntil { viewModel.loadState == .loaded }
    #expect(viewModel.mode == .group)
    #expect(viewModel.confirmed == [1, 3])
    #expect(viewModel.draft == [1, 3])
    #expect(viewModel.syncStatus == .saved)
    #expect(!viewModel.canConfirm)
    #expect(viewModel.isHost)
  }

  @Test func aSavedDraftWinsOverTheConfirmedSlots() async throws {
    let world = World(grid: grid)
    try confirmDirectly("host", [1], world)
    let drafts = InMemoryDraftStore()
    drafts.save([1, 2], sessionID: "s1", userID: "host")
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world, drafts: drafts))
    let task = started(viewModel)
    defer { task.cancel() }

    await waitUntil { viewModel.loadState == .loaded }
    #expect(viewModel.draft == [1, 2])
    #expect(viewModel.confirmed == [1])
    #expect(viewModel.syncStatus == .unconfirmedChanges)
  }

  @Test func nonParticipantsGetNoAccess() async {
    let world = World(grid: grid)
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "stranger", services: services("stranger", world))
    let task = started(viewModel)
    defer { task.cancel() }

    await waitUntil { viewModel.loadState == .noAccess }
  }

  // MARK: Toggling and confirming

  @Test func togglingEditsAndSavesTheDraftOnlyInMyTimes() async {
    let world = World(grid: grid)
    let drafts = InMemoryDraftStore()
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "guest", services: services("guest", world, drafts: drafts))
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }

    viewModel.cellTapped(slot: 5)
    viewModel.cellTapped(slot: 7)
    viewModel.cellTapped(slot: 5)
    viewModel.cellTapped(slot: 196)  // out of range
    viewModel.cellTapped(slot: -1)
    #expect(viewModel.draft == [7])
    #expect(drafts.load(sessionID: "s1", userID: "guest") == [7])
    #expect(viewModel.syncStatus == .notConfirmed)

    viewModel.mode = .group
    viewModel.cellTapped(slot: 9)
    #expect(viewModel.draft == [7])
  }

  @Test func confirmSavesTheDraftClearsItAndShowsGroupMode() async {
    let world = World(grid: grid)
    let drafts = InMemoryDraftStore()
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "guest", services: services("guest", world, drafts: drafts))
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }

    viewModel.cellTapped(slot: 9)
    viewModel.cellTapped(slot: 2)
    viewModel.confirmTapped()

    let saved = world.availability.records(sessionID: "s1")
    #expect(saved.count == 1)
    #expect(saved.first?.userId == "guest")
    #expect(saved.first?.slots == [2, 9])
    #expect(saved.first?.source == .manual)
    #expect(drafts.load(sessionID: "s1", userID: "guest") == nil)
    #expect(viewModel.mode == .group)
    #expect(viewModel.confirmed == [2, 9])
    #expect(!viewModel.canConfirm)
    await waitUntil { viewModel.group.counts[2] == 1 }
    #expect(viewModel.group.respondedCount == 1)
    #expect(viewModel.syncStatus == .saved)
  }

  /// The task's second named check: other participants' confirms update the counts live.
  @Test func anotherParticipantsConfirmUpdatesTheCountsLive() async throws {
    let world = World(grid: grid)
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world))
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }
    #expect(viewModel.group.respondedCount == 0)

    try confirmDirectly("guest", [5, 6], world)
    await waitUntil { viewModel.group.respondedCount == 1 }
    #expect(viewModel.group.counts[5] == 1)
    #expect(viewModel.group.counts[6] == 1)

    try confirmDirectly("third", [6], world)
    await waitUntil { viewModel.group.counts[6] == 2 }
    #expect(viewModel.group.respondedCount == 2)
    #expect(HeatLevel.level(count: viewModel.group.counts[6], participantCount: 3) == 3)
  }

  @Test func anOfflineConfirmIsSavedLocallyUntilTheServerAcknowledgesIt() async {
    let world = World(grid: grid)
    let connectivity = FakeConnectivityMonitor(isOnline: false)
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "guest",
      services: services("guest", world, connectivity: connectivity))
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }
    #expect(!viewModel.isOnline)

    viewModel.cellTapped(slot: 1)
    viewModel.confirmTapped()
    await waitUntil { viewModel.syncStatus == .savedLocally }

    connectivity.setOnline(true)
    world.availability.acknowledgePendingWrites()
    await waitUntil { viewModel.syncStatus == .saved }
    #expect(viewModel.isOnline)
  }

  @Test func aConfirmFromYourOtherDeviceReplacesTheDraftOnlyWithoutUnconfirmedChanges() async throws
  {
    let world = World(grid: grid)
    try confirmDirectly("host", [1], world)
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world))
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }

    // No unconfirmed changes: the draft follows the other device.
    try confirmDirectly("host", [2], world)
    await waitUntil { viewModel.confirmed == [2] }
    #expect(viewModel.draft == [2])

    // Unconfirmed changes: the draft is kept.
    viewModel.mode = .mine
    viewModel.cellTapped(slot: 8)
    try confirmDirectly("host", [3], world)
    await waitUntil { viewModel.confirmed == [3] }
    #expect(viewModel.draft == [2, 8])
    #expect(viewModel.syncStatus == .unconfirmedChanges)
  }

  @Test func theDraftSurvivesANewViewModel() async {
    let world = World(grid: grid)
    let drafts = InMemoryDraftStore()
    let first = SessionViewModel(
      sessionID: "s1", userID: "guest", services: services("guest", world, drafts: drafts))
    let firstTask = started(first)
    await waitUntil { first.loadState == .loaded }
    first.cellTapped(slot: 4)
    firstTask.cancel()

    let second = SessionViewModel(
      sessionID: "s1", userID: "guest", services: services("guest", world, drafts: drafts))
    let secondTask = started(second)
    defer { secondTask.cancel() }
    await waitUntil { second.loadState == .loaded }
    #expect(second.draft == [4])
    #expect(second.mode == .mine)
  }

  // MARK: Recommendations (T-26)

  /// AC-13: up to three times appear once two people have confirmed, most free first, and
  /// they follow later confirms live.
  @Test func recommendationsAppearOnceTwoPeopleConfirmAndUpdateLive() async throws {
    let world = World(grid: grid)
    let beforeGrid = grid.interval(of: 0).start.addingTimeInterval(-3600)
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world), now: { beforeGrid })
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }
    #expect(viewModel.recommendations.isEmpty)

    try confirmDirectly("guest", [5, 6, 9], world)
    await waitUntil { viewModel.group.respondedCount == 1 }
    #expect(viewModel.recommendations.isEmpty)  // only one person has confirmed

    try confirmDirectly("third", [9, 6], world)
    await waitUntil { viewModel.group.respondedCount == 2 }
    #expect(
      viewModel.recommendations == [
        Recommendation(slot: 6, freeCount: 2),
        Recommendation(slot: 9, freeCount: 2),
        Recommendation(slot: 5, freeCount: 1),
      ])

    viewModel.mode = .mine
    viewModel.cellTapped(slot: 9)
    viewModel.confirmTapped()
    await waitUntil { viewModel.group.respondedCount == 3 }
    #expect(viewModel.recommendations.first == Recommendation(slot: 9, freeCount: 3))
  }

  @Test func recommendationsSkipTimesThatHaveStarted() async throws {
    let world = World(grid: grid)
    try confirmDirectly("guest", [3, 4, 20], world)
    try confirmDirectly("third", [3, 4], world)
    let atSlot4 = grid.interval(of: 4).start
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "host", services: services("host", world), now: { atSlot4 })
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }

    // Slot 3 is over and slot 4 starts now, so only slot 20 is still upcoming.
    #expect(viewModel.recommendations == [Recommendation(slot: 20, freeCount: 1)])
  }

  // MARK: Errors

  @Test func aRejectedConfirmKeepsTheSelectionAndShowsAnError() async {
    let world = World(grid: grid)
    let manual = ManualAvailabilityService(rejectWith: SessionError.noAccess)
    let drafts = InMemoryDraftStore()
    let base = services("guest", world, drafts: drafts)
    let custom = AppServices(
      auth: base.auth, sessions: base.sessions, connectivity: base.connectivity,
      availability: manual, drafts: drafts, calendar: base.calendar)
    let viewModel = SessionViewModel(sessionID: "s1", userID: "guest", services: custom)
    let task = started(viewModel)
    defer { task.cancel() }
    manual.send(AvailabilitySnapshot(availabilities: [], ownHasPendingWrites: false))
    await waitUntil { viewModel.loadState == .loaded }

    viewModel.cellTapped(slot: 3)
    viewModel.confirmTapped()
    await waitUntil { viewModel.errorMessage != nil }
    #expect(viewModel.draft == [3])
    #expect(drafts.load(sessionID: "s1", userID: "guest") == [3])
  }

  @Test func confirmWhileSignedOutShowsAnErrorAndStaysInMyTimes() async {
    let world = World(grid: grid)
    let auth = FakeAuthService(currentUserID: "guest")
    let viewModel = SessionViewModel(
      sessionID: "s1", userID: "guest",
      services: AppServices.fake(
        auth: auth, database: world.sessions, availabilityDatabase: world.availability))
    let task = started(viewModel)
    defer { task.cancel() }
    await waitUntil { viewModel.loadState == .loaded }

    try? auth.signOut()
    viewModel.cellTapped(slot: 1)
    viewModel.confirmTapped()
    #expect(viewModel.errorMessage != nil)
    #expect(viewModel.mode == .mine)
    #expect(world.availability.records(sessionID: "s1").isEmpty)
  }
}

/// An availability service whose snapshots the test sends by hand.
private final class ManualAvailabilityService: AvailabilityService, @unchecked Sendable {
  private let stream: AsyncThrowingStream<AvailabilitySnapshot, Error>
  private let continuation: AsyncThrowingStream<AvailabilitySnapshot, Error>.Continuation
  private let rejection: SessionError?

  init(rejectWith rejection: SessionError? = nil) {
    (stream, continuation) = AsyncThrowingStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    self.rejection = rejection
  }

  func send(_ snapshot: AvailabilitySnapshot) { continuation.yield(snapshot) }

  func availability(sessionID: String) -> AsyncThrowingStream<AvailabilitySnapshot, Error> {
    stream
  }

  func confirm(
    sessionID: String, slots: Set<Int>, source: Availability.Source,
    onError: @escaping @Sendable @MainActor (Error) -> Void
  ) throws {
    if let rejection { Task { @MainActor in onError(rejection) } }
  }
}

// Controlled clock and service rejection exercise dialog races and retry behavior.
private final class FinalSelectionClock: @unchecked Sendable {
  private let lock = NSLock()
  private var date: Date
  init(_ date: Date) { self.date = date }
  func read() -> Date { lock.withLock { date } }
  func set(_ value: Date) { lock.withLock { date = value } }
}

private final class FinalWriteService: SessionService, @unchecked Sendable {
  private let base: any SessionService
  private let lock = NSLock()
  private var reject = true
  init(base: any SessionService) { self.base = base }
  func allowWrites() { lock.withLock { reject = false } }
  func sessions(for userID: String) -> AsyncThrowingStream<[Session], Error> {
    base.sessions(for: userID)
  }
  func session(id: String) -> AsyncThrowingStream<Session, Error> { base.session(id: id) }
  func createSession(name: String, grid: GridSpec) async throws -> Session {
    try await base.createSession(name: name, grid: grid)
  }
  func joinSession(code: String) async throws -> Session { try await base.joinSession(code: code) }
  func setFinalSlot(
    sessionID: String, slot: Int, onError: @escaping @Sendable @MainActor (Error) -> Void
  ) {
    if lock.withLock({ reject }) {
      Task { @MainActor in onError(SessionError.unavailable) }
    } else {
      base.setFinalSlot(sessionID: sessionID, slot: slot, onError: onError)
    }
  }
}
