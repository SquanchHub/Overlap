import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.

/// T-25a: importing busy times into the Session screen's draft (AC-17, AC-14).
/// See design.md §3 "Importing", §4.4 "Import from calendar", and the ViewModels row of §5.3.
@MainActor
struct SessionImportTests {
  private let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-23")
  private let sessions: FakeSessionDatabase
  private let availability = FakeAvailabilityDatabase()

  init() {
    sessions = FakeSessionDatabase(sessions: [
      Session(
        id: "s1", name: "Study group", code: "K7MQ2X", hostId: "host",
        participantIds: ["host", "guest"], grid: grid, createdAt: Date())
    ])
  }

  /// Every slot except the first hour (slots 0 and 1), which the default fake calendar marks busy.
  private var allButFirstHour: Set<Int> { Set(2..<grid.slotCount) }

  private func loadedModel(
    calendar: FakeCalendarService = FakeCalendarService(),
    drafts: InMemoryDraftStore = InMemoryDraftStore()
  ) async -> (SessionViewModel, Task<Void, Never>) {
    let services = AppServices.fake(
      auth: FakeAuthService(currentUserID: "guest"), database: sessions,
      availabilityDatabase: availability, drafts: drafts, calendar: calendar)
    let model = SessionViewModel(sessionID: "s1", userID: "guest", services: services)
    let task = Task { await model.start() }
    for _ in 0..<500 where model.loadState != .loaded {
      try? await Task.sleep(for: .milliseconds(5))
    }
    #expect(model.loadState == .loaded)
    return (model, task)
  }

  @Test func anEmptyDraftTakesTheImportRightAway() async {
    let drafts = InMemoryDraftStore()
    let calendar = FakeCalendarService()
    let (model, task) = await loadedModel(calendar: calendar, drafts: drafts)
    defer { task.cancel() }

    await model.importTapped()

    #expect(calendar.accessRequestCount == 1)
    #expect(model.pendingImport == nil)
    #expect(model.draft == allButFirstHour)
    // Saved on the phone like any toggle, but nothing is uploaded until Confirm.
    #expect(drafts.load(sessionID: "s1", userID: "guest") == allButFirstHour)
    #expect(availability.records(sessionID: "s1").isEmpty)
    #expect(model.syncStatus == .notConfirmed)
    #expect(!model.calendarAccessDenied)
  }

  @Test func aNonEmptyDraftIsReplacedOnlyAfterConfirmation() async {
    let (model, task) = await loadedModel()
    defer { task.cancel() }
    model.cellTapped(slot: 0)

    await model.importTapped()
    #expect(model.pendingImport == allButFirstHour)
    #expect(model.draft == [0])

    model.confirmImportReplace()
    #expect(model.pendingImport == nil)
    #expect(model.draft == allButFirstHour)
  }

  @Test func cancellingTheReplaceKeepsTheDraft() async {
    let drafts = InMemoryDraftStore()
    let (model, task) = await loadedModel(drafts: drafts)
    defer { task.cancel() }
    model.cellTapped(slot: 0)

    await model.importTapped()
    model.cancelImportReplace()

    #expect(model.pendingImport == nil)
    #expect(model.draft == [0])
    #expect(drafts.load(sessionID: "s1", userID: "guest") == [0])
    // A cancelled import doesn't make the next Confirm a calendar one.
    model.confirmTapped()
    #expect(availability.records(sessionID: "s1").first?.source == .manual)
  }

  @Test func deniedAccessShowsTheNoteAndHandMarkingStillWorks() async {
    let calendar = FakeCalendarService(granted: false)
    let (model, task) = await loadedModel(calendar: calendar)
    defer { task.cancel() }
    model.cellTapped(slot: 4)

    await model.importTapped()

    #expect(model.calendarAccessDenied)
    #expect(model.errorMessage == nil)  // AC-17: no error
    #expect(model.pendingImport == nil)
    #expect(model.draft == [4])
    model.cellTapped(slot: 5)
    #expect(model.draft == [4, 5])

    // Turning access on in Settings and trying again clears the note.
    calendar.setGranted(true)
    await model.importTapped()
    #expect(!model.calendarAccessDenied)
    #expect(model.pendingImport == allButFirstHour)
  }

  @Test func aCalendarReadFailureShowsAMessageAndKeepsTheDraft() async {
    let calendar = FakeCalendarService()
    calendar.setFailure(CalendarAccessError.denied)
    let (model, task) = await loadedModel(calendar: calendar)
    defer { task.cancel() }
    model.cellTapped(slot: 3)

    await model.importTapped()

    #expect(model.errorMessage == String(localized: "session.import.error"))
    #expect(model.draft == [3])
    #expect(model.pendingImport == nil)
  }

  @Test func confirmAfterAnImportIsMarkedAsCalendarEvenAfterEdits() async {
    let (model, task) = await loadedModel()
    defer { task.cancel() }

    await model.importTapped()
    model.cellTapped(slot: 2)  // an edit after importing
    model.confirmTapped()

    let saved = availability.records(sessionID: "s1").first
    #expect(saved?.source == .calendar)
    #expect(saved.map { Set($0.slots) } == allButFirstHour.subtracting([2]))

    // The next Confirm without a new import is manual again.
    model.mode = .mine
    model.cellTapped(slot: 2)
    model.confirmTapped()
    #expect(availability.records(sessionID: "s1").first?.source == .manual)
  }

  @Test func eventsOutsideTheGridChangeNothing() async {
    let calendar = FakeCalendarService { interval in
      [DateInterval(start: interval.end, duration: 3600)]
    }
    let (model, task) = await loadedModel(calendar: calendar)
    defer { task.cancel() }

    await model.importTapped()
    #expect(model.draft == Set(0..<grid.slotCount))
  }

  @Test func importDoesNothingInGroupMode() async {
    let calendar = FakeCalendarService()
    let (model, task) = await loadedModel(calendar: calendar)
    defer { task.cancel() }
    model.mode = .group

    await model.importTapped()
    #expect(calendar.accessRequestCount == 0)
    #expect(model.draft.isEmpty)
  }
}
