import Foundation
import Observation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-12-02-kush-arora-t34-calendar-busy-drafts.md.
// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-start-session.md.
// T-35 (adding friends): Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
@MainActor
@Observable
final class StartSessionViewModel {
  var name = ""
  var startDate: Date
  var useCalendar = true
  private(set) var isLoading = false
  private(set) var isOnline: Bool
  private(set) var errorMessage: String?
  private(set) var createdSession: Session?
  /// T-35: the host's friends, and the ones picked to add to the new session (AC-20).
  private(set) var friends: [UserProfile] = []
  private(set) var selectedFriendIDs: Set<String>
  /// Friends added after the session was created, and how many couldn't be added.
  private(set) var addedFriends: [UserProfile] = []
  private(set) var failedFriendCount = 0

  @ObservationIgnored private let services: AppServices
  @ObservationIgnored private let busyStore: (any DayMarksStore)?
  @ObservationIgnored private let userID: String
  @ObservationIgnored private let timeZone: TimeZone

  init(
    services: AppServices, userID: String, busyStore: (any DayMarksStore)? = nil,
    date: Date = .now, timeZone: TimeZone = .current, selectedFriendIDs: Set<String> = []
  ) {
    self.selectedFriendIDs = selectedFriendIDs
    self.busyStore = busyStore
    self.services = services
    self.userID = userID
    self.timeZone = timeZone
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    startDate = calendar.startOfDay(for: date)
    isOnline = services.connectivity.isOnline
  }

  var busyCount: Int { busySlots(in: grid).count }

  var calendarStatus: MarksSyncStatus? {
    guard let busyStore else { return nil }
    _ = busyStore.marks(on: CalendarDate(startDate, in: timeZone))
    return (busyStore as? any MarksSyncReporting)?.syncStatus
  }

  private var grid: GridSpec { .standard(startDay: startDate, timeZone: timeZone) }

  var canCreate: Bool {
    !isLoading && createdSession == nil
      && (!useCalendar || (calendarStatus != .loading && calendarStatus != .failed))
      && (1...60).contains(name.trimmingCharacters(in: .whitespacesAndNewlines).count)
  }

  /// T-35: picks or unpicks a friend before the session is created.
  func toggleFriend(id: String) {
    guard createdSession == nil, !isLoading, friends.contains(where: { $0.userId == id }) else {
      return
    }
    if selectedFriendIDs.contains(id) {
      selectedFriendIDs.remove(id)
    } else {
      selectedFriendIDs.insert(id)
    }
  }

  /// T-35: keeps `friends` current, and drops picks of anyone no longer in the list. Without
  /// friends (or if they can't load) the picker is empty.
  func observeFriends() async {
    do {
      for try await list in services.friends.friends(userID: userID) {
        friends = list
        if createdSession == nil {
          selectedFriendIDs.formIntersection(list.map(\.userId))
        }
      }
    } catch {
      return
    }
  }

  func observeConnectivity() async {
    for await online in services.connectivity.updates() {
      if Task.isCancelled { return }
      isOnline = online
    }
  }

  func createTapped() async {
    guard canCreate else { return }
    guard services.auth.currentUserID == userID, !userID.isEmpty else {
      errorMessage = String(localized: "start.signInAgain")
      return
    }
    guard services.connectivity.isOnline else {
      errorMessage = String(localized: "start.offline")
      return
    }
    errorMessage = nil
    isLoading = true
    defer { isLoading = false }
    do {
      let grid = self.grid
      let busy = useCalendar ? busySlots(in: grid) : []
      let session = try await services.sessions.createSession(name: name, grid: grid)
      guard services.auth.currentUserID == userID else {
        errorMessage = String(localized: "start.signInAgain")
        return
      }
      if !busy.isEmpty {
        let now = Date.now
        let free = Set(
          (0..<grid.slotCount).filter {
            !busy.contains($0) && grid.interval(of: $0).start > now
          })
        services.drafts.save(free, sessionID: session.id, userID: userID)
      }
      await addSelectedFriends(to: session)
      createdSession = session
    } catch is CancellationError {
      return
    } catch {
      switch error as? SessionError {
      case .offline: errorMessage = String(localized: "start.offline")
      case .unauthenticated: errorMessage = String(localized: "start.signInAgain")
      default: errorMessage = String(localized: "start.failure")
      }
    }
  }
  /// T-35: adds each picked friend, one write each. A failure doesn't undo the session; the
  /// created screen says how many couldn't be added, and the code still works for them.
  private func addSelectedFriends(to session: Session) async {
    addedFriends = []
    failedFriendCount = 0
    for friend in friends where selectedFriendIDs.contains(friend.userId) {
      do {
        try await services.sessions.addParticipant(sessionID: session.id, userID: friend.userId)
        addedFriends.append(friend)
      } catch {
        failedFriendCount += 1
      }
    }
  }

  private func busySlots(in grid: GridSpec) -> Set<Int> {
    guard let busyStore, let start = CalendarDate(isoString: grid.startDate) else { return [] }
    let intervals = (0..<grid.dayCount).flatMap { offset in
      let day = start.adding(days: offset)
      return busyStore.marks(on: day).compactMap { minute -> DateInterval? in
        guard let begin = day.instant(minuteOfDay: minute, in: timeZone) else { return nil }
        return DateInterval(start: begin, duration: 1800)
      }
    }
    return BusySlots.busySlots(intervals, grid: grid)
  }

}
