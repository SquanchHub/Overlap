import Foundation
import Observation
import OverlapCore

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md
// and docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md.
// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-pick-time.md.
// T-25a calendar import: Claude Code (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.

/// State for the shared Session screen (T-21; the screen itself is T-22): your draft and
/// confirmed times, the group's live counts, recommended times (T-26), the final time (T-27),
/// and calendar import (T-25a). See design.md §3.
@MainActor
@Observable
final class SessionViewModel {
  enum LoadState: Equatable {
    case loading, loaded, noAccess, failed
  }

  enum Mode: Equatable {
    case mine, group
  }

  private(set) var loadState: LoadState = .loading
  private(set) var session: Session?
  /// Set by the mode picker; also switched to Group after Confirm.
  var mode: Mode = .mine
  private(set) var draft: Set<Int> = []
  /// Your slots from your own availability document; nil until your first Confirm.
  private(set) var confirmed: Set<Int>?
  private(set) var group = GroupAvailability(counts: [], respondedCount: 0, participantCount: 0)
  /// Up to three upcoming slots, most free participants first; empty until two people have
  /// confirmed (AC-13). Recomputed with `group`.
  private(set) var recommendations: [Recommendation] = []
  private(set) var isOnline: Bool
  private(set) var errorMessage: String?
  private(set) var isRemoving = false
  private(set) var ownHasPendingWrites = false
  private(set) var pendingFinalSlot: Int?
  /// True after the user turned down calendar access; the screen shows a plain note (AC-17).
  private(set) var calendarAccessDenied = false
  /// Free slots from an import, waiting for the user to agree to replace a non-empty draft.
  private(set) var pendingImport: Set<Int>?
  private(set) var isImporting = false

  let sessionID: String
  let userID: String

  var isHost: Bool { session?.hostId == userID }

  var syncStatus: SyncStatus {
    SyncStatus.derive(
      hasConfirmed: confirmed != nil, draft: draft, confirmed: confirmed ?? [],
      hasPendingWrites: ownHasPendingWrites)
  }

  /// Confirm is enabled after loading, when you've never confirmed or the draft has changed.
  /// Confirming an empty selection is allowed ("not free at any of these times").
  var canConfirm: Bool {
    loadState == .loaded && (confirmed == nil || draft != confirmed)
  }

  @ObservationIgnored private let services: AppServices
  @ObservationIgnored private let now: @Sendable () -> Date
  @ObservationIgnored private var availabilities: [Availability] = []
  @ObservationIgnored private var hasSession = false
  @ObservationIgnored private var hasAvailability = false
  @ObservationIgnored private var finalWriteRevision = 0
  /// Whether an import was applied since the last Confirm; makes the next Confirm `.calendar`.
  @ObservationIgnored private var importedSinceConfirm = false

  /// Stores only its arguments; listening starts in `start()` (design.md §1).
  /// `now` is the clock used to skip past slots in recommendations; tests pass a fixed one.
  init(
    sessionID: String, userID: String, services: AppServices,
    now: @escaping @Sendable () -> Date = { Date() }
  ) {
    self.sessionID = sessionID
    self.userID = userID
    self.services = services
    self.now = now
    isOnline = services.connectivity.isOnline
  }

  /// Listens to the session, its availability, and connectivity until the view's task ends.
  func start() async {
    await withTaskGroup(of: Void.self) { tasks in
      tasks.addTask { await self.listenToSession() }
      tasks.addTask { await self.listenToAvailability() }
      tasks.addTask { await self.listenToConnectivity() }
    }
  }

  /// Toggles one slot of your draft in My Times mode, and saves the draft on this device.
  func cellTapped(slot: Int) {
    if mode == .group {
      pickTapped(slot: slot)
      return
    }
    guard loadState == .loaded, mode == .mine, let session,
      (0..<session.grid.slotCount).contains(slot)
    else { return }
    if draft.contains(slot) { draft.remove(slot) } else { draft.insert(slot) }
    services.drafts.save(draft, sessionID: sessionID, userID: userID)
  }

  func removeSession(_ action: SessionRemoval) async -> Bool {
    guard !isRemoving else { return false }
    isRemoving = true
    errorMessage = nil
    defer { isRemoving = false }
    do {
      try await services.sessions.removeSession(id: sessionID, action: action)
      services.drafts.clear(sessionID: sessionID, userID: userID)
      return true
    } catch {
      errorMessage =
        (error as? SessionError) == .offline
        ? String(localized: "session.remove.offline") : String(localized: "session.remove.failed")
      return false
    }
  }

  func canPick(slot: Int) -> Bool {
    guard loadState == .loaded, isHost, services.auth.currentUserID == userID,
      let session, session.grid.isValid, (0..<session.grid.slotCount).contains(slot)
    else { return false }
    return session.grid.interval(of: slot).start > now()
  }

  func pickTapped(slot: Int) {
    guard canPick(slot: slot) else { return }
    pendingFinalSlot = slot
  }

  func cancelFinalSlot() { pendingFinalSlot = nil }

  func confirmFinalSlot() {
    guard let slot = pendingFinalSlot else { return }
    pendingFinalSlot = nil
    // The account, permissions or clock can change while the dialog is open.
    guard canPick(slot: slot) else { return }
    finalWriteRevision += 1
    let revision = finalWriteRevision
    errorMessage = nil
    services.sessions.setFinalSlot(sessionID: sessionID, slot: slot) { [weak self] error in
      guard let self, self.services.auth.currentUserID == self.userID,
        self.finalWriteRevision == revision
      else { return }
      self.errorMessage =
        (error as? SessionError) == .unauthenticated
        ? String(localized: "session.error.signedOut")
        : String(localized: "session.final.error")
    }
  }

  /// Saves the draft as your availability without waiting for the server, then shows Group mode.
  func confirmTapped() {
    guard canConfirm else { return }
    let slots = draft
    do {
      try services.availability.confirm(
        sessionID: sessionID, slots: slots, source: importedSinceConfirm ? .calendar : .manual
      ) { [weak self] error in
        self?.confirmFailed(slots: slots, error: error)
      }
    } catch {
      confirmFailed(slots: slots, error: error)
      return
    }
    services.drafts.clear(sessionID: sessionID, userID: userID)
    importedSinceConfirm = false
    // The listener reports the cached write right away; setting it here keeps the status from
    // flashing "Unconfirmed changes" until it does.
    confirmed = slots
    errorMessage = nil
    mode = .group
  }

  // MARK: Calendar import (T-25a)

  /// Reads busy times from the device calendar and turns the rest of the grid into the draft.
  /// Asks before replacing a non-empty draft. Nothing is uploaded until Confirm, and only free
  /// slot numbers are ever uploaded (AC-14). See design.md §4.4.
  func importTapped() async {
    guard loadState == .loaded, mode == .mine, !isImporting, let grid = session?.grid,
      grid.isValid
    else { return }
    isImporting = true
    defer { isImporting = false }
    errorMessage = nil
    guard await services.calendar.requestReadAccess() else {
      calendarAccessDenied = true
      return
    }
    calendarAccessDenied = false
    let busy: [DateInterval]
    do {
      busy = try await services.calendar.busyIntervals(in: grid.fullInterval())
    } catch {
      errorMessage = String(localized: "session.import.error")
      return
    }
    // The account can change while the calendar is read.
    guard services.auth.currentUserID == userID else { return }
    let free = BusySlots.freeSlots(busy: busy, grid: grid)
    if draft.isEmpty { applyImport(free) } else { pendingImport = free }
  }

  func confirmImportReplace() {
    guard let free = pendingImport else { return }
    pendingImport = nil
    applyImport(free)
  }

  func cancelImportReplace() { pendingImport = nil }

  private func applyImport(_ free: Set<Int>) {
    draft = free
    importedSinceConfirm = true
    services.drafts.save(draft, sessionID: sessionID, userID: userID)
  }

  // MARK: Listening

  private func listenToSession() async {
    do {
      for try await value in services.sessions.session(id: sessionID) {
        session = value
        hasSession = true
        recomputeGroup()
        finishLoadingIfReady()
      }
    } catch {
      streamFailed(error)
    }
  }

  private func listenToAvailability() async {
    do {
      for try await snapshot in services.availability.availability(sessionID: sessionID) {
        receive(snapshot)
      }
    } catch {
      streamFailed(error)
    }
  }

  private func listenToConnectivity() async {
    for await online in services.connectivity.updates() {
      isOnline = online
    }
  }

  private func receive(_ snapshot: AvailabilitySnapshot) {
    availabilities = snapshot.availabilities
    ownHasPendingWrites = snapshot.ownHasPendingWrites
    let own = snapshot.availabilities.first { $0.userId == userID }.map { Set($0.slots) }
    if loadState == .loaded {
      // A change to your own document, for example a confirm from your other device, replaces
      // the draft only when you have no unconfirmed changes.
      if draft == (confirmed ?? []) { draft = own ?? [] }
      confirmed = own
    }
    hasAvailability = true
    recomputeGroup()
    finishLoadingIfReady()
  }

  /// The draft is built only once both first snapshots have arrived, so it never starts from
  /// incomplete data (design.md §2.2).
  private func finishLoadingIfReady() {
    guard loadState == .loading, hasSession, hasAvailability else { return }
    let own = availabilities.first { $0.userId == userID }.map { Set($0.slots) }
    confirmed = own
    draft = services.drafts.load(sessionID: sessionID, userID: userID) ?? own ?? []
    mode = own == nil ? .mine : .group
    loadState = .loaded
  }

  private func recomputeGroup() {
    guard let session else { return }
    group = GroupAvailability.combine(
      availabilities, participantIds: session.participantIds, grid: session.grid)
    recommendations = Recommender.recommend(group, grid: session.grid, now: now())
  }

  // MARK: Errors

  private func streamFailed(_ error: Error) {
    if error is CancellationError { return }
    switch error as? SessionError {
    case .noAccess, .notFound:
      loadState = .noAccess
    default:
      errorMessage = Self.message(for: error, saving: false)
      if loadState == .loading { loadState = .failed }
    }
  }

  /// Keeps the attempted selection as the draft so nothing the user marked is lost.
  private func confirmFailed(slots: Set<Int>, error: Error) {
    draft = slots
    services.drafts.save(slots, sessionID: sessionID, userID: userID)
    errorMessage = Self.message(for: error, saving: true)
  }

  private static func message(for error: Error, saving: Bool) -> String {
    switch error as? SessionError {
    case .unauthenticated: String(localized: "session.error.signedOut")
    case .noAccess, .notFound: String(localized: "session.error.noAccess")
    default:
      saving
        ? String(localized: "session.error.saveFailed")
        : String(localized: "session.error.loadFailed")
    }
  }
}
