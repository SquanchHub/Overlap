import Foundation

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
// T-21 added `availability` and `drafts`; AI assistance: Claude (Claude Opus 5.5), see
// docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.
struct AppServices: Sendable {
  let auth: any AuthService
  let sessions: any SessionService
  let connectivity: any ConnectivityMonitor
  let availability: any AvailabilityService
  let drafts: any DraftStore
  // T-25a; AI assistance: docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.
  let calendar: any CalendarService

  static func fake(
    auth: FakeAuthService = FakeAuthService(),
    database: FakeSessionDatabase = FakeSessionDatabase(),
    connectivity: FakeConnectivityMonitor = FakeConnectivityMonitor(),
    availabilityDatabase: FakeAvailabilityDatabase = FakeAvailabilityDatabase(),
    drafts: any DraftStore = InMemoryDraftStore(),
    calendar: any CalendarService = FakeCalendarService()
  ) -> AppServices {
    AppServices(
      auth: auth,
      sessions: FakeSessionService(auth: auth, database: database, connectivity: connectivity),
      connectivity: connectivity,
      availability: FakeAvailabilityService(
        auth: auth, sessions: database, database: availabilityDatabase,
        connectivity: connectivity),
      drafts: drafts, calendar: calendar)
  }
}
