import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-start-session.md.
@MainActor
struct StartSessionViewModelTests {
  @Test func validatesTrimmedName() async {
    let services = AppServices.fake(auth: FakeAuthService(currentUserID: "host"))
    let model = StartSessionViewModel(services: services, userID: "host")
    for name in ["", " \n ", String(repeating: "a", count: 61)] {
      model.name = name
      #expect(!model.canCreate)
      await model.createTapped()
      #expect(model.createdSession == nil)
    }
    model.name = "  Study  "
    #expect(model.canCreate)
  }

  @Test func createsStandardGridAndPreservesResultOnRepeatedTap() async throws {
    let services = AppServices.fake(auth: FakeAuthService(currentUserID: "host"))
    let timeZone = try #require(TimeZone(identifier: "America/Chicago"))
    let model = StartSessionViewModel(services: services, userID: "host", timeZone: timeZone)
    model.name = " Study group "
    await model.createTapped()
    let created = try #require(model.createdSession)
    #expect(created.name == "Study group")
    #expect(created.grid.timeZoneID == timeZone.identifier)
    #expect(created.grid.dayCount == 7)
    #expect(created.grid.dayStartMinute == 480)
    #expect(created.grid.dayEndMinute == 1320)
    #expect(created.grid.slotMinutes == 30)
    #expect(created.participantIds == ["host"])
    #expect(!model.canCreate)
    await model.createTapped()
    #expect(model.createdSession == created)
    var sessions = services.sessions.sessions(for: "host").makeAsyncIterator()
    #expect(try await sessions.next()?.count == 1)
  }

  @Test func retriesSameFormAfterConnectionReturns() async {
    let connectivity = FakeConnectivityMonitor(isOnline: false)
    let services = AppServices.fake(
      auth: FakeAuthService(currentUserID: "host"), connectivity: connectivity)
    let model = StartSessionViewModel(services: services, userID: "host")
    model.name = "Study"
    await model.createTapped()
    #expect(model.createdSession == nil)
    #expect(model.errorMessage == String(localized: "start.offline"))
    #expect(!model.isLoading)
    connectivity.setOnline(true)
    await model.createTapped()
    #expect(model.createdSession != nil)
    #expect(model.errorMessage == nil)
    #expect(!model.isLoading)
  }

  @Test func refusesSubmissionAfterAccountChanges() async {
    let auth = FakeAuthService(currentUserID: "another-user")
    let model = StartSessionViewModel(services: .fake(auth: auth), userID: "host")
    model.name = "Study"
    await model.createTapped()
    #expect(model.createdSession == nil)
    #expect(model.errorMessage == String(localized: "start.signInAgain"))
  }
  @Test(arguments: [true, false])
  func calendarBusyHourSeedsOnlyTheEditableDraft(usesCalendar: Bool) async throws {
    let zone = try #require(TimeZone(identifier: "America/Chicago"))
    let future = Date.now.addingTimeInterval(172_800)
    let busyStore = InMemoryDayMarksStore()
    busyStore.setMarks([540, 570], on: CalendarDate(future, in: zone))
    let services = AppServices.fake(auth: FakeAuthService(currentUserID: "host"))
    let model = StartSessionViewModel(
      services: services, userID: "host", busyStore: busyStore, date: future, timeZone: zone)
    model.name = "Study group"
    model.useCalendar = usesCalendar
    await model.createTapped()

    let created = try #require(model.createdSession)
    let draft = services.drafts.load(sessionID: created.id, userID: "host")
    if usesCalendar {
      #expect(draft == Set(0..<created.grid.slotCount).subtracting([2, 3]))
    } else {
      #expect(draft == nil)
    }
    var confirmed = services.availability.availability(sessionID: created.id).makeAsyncIterator()
    #expect(try await confirmed.next()?.availabilities.isEmpty == true)
  }

}
