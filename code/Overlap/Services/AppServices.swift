import Foundation

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
struct AppServices: Sendable {
  let auth: any AuthService
  let sessions: any SessionService
  let connectivity: any ConnectivityMonitor

  static func fake(
    auth: FakeAuthService = FakeAuthService(),
    database: FakeSessionDatabase = FakeSessionDatabase(),
    connectivity: FakeConnectivityMonitor = FakeConnectivityMonitor()
  ) -> AppServices {
    AppServices(
      auth: auth,
      sessions: FakeSessionService(auth: auth, database: database, connectivity: connectivity),
      connectivity: connectivity)
  }
}
