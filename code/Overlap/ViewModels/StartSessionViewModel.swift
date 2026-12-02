import Foundation
import Observation
import OverlapCore

// AI assistance: docs/ai-assistance/2026-12-02-kush-arora-t34-calendar-busy-drafts.md.
// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-start-session.md.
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

  @ObservationIgnored private let services: AppServices
  @ObservationIgnored private let busyStore: (any DayMarksStore)?
  @ObservationIgnored private let userID: String
  @ObservationIgnored private let timeZone: TimeZone

  init(
    services: AppServices, userID: String, busyStore: (any DayMarksStore)? = nil,
    date: Date = .now, timeZone: TimeZone = .current
  ) {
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
