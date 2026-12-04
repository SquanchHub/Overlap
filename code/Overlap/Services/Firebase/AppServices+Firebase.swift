import FirebaseCore
import FirebaseFirestore

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-firestore-sessions.md.
extension AppServices {
  static func live() -> AppServices {
    let auth = FirebaseAuthService()
    let connectivity = NWConnectivityMonitor()
    let database = FirebaseApp.app().map { Firestore.firestore(app: $0) }
    return AppServices(
      auth: auth,
      sessions: FirestoreSessionService(auth: auth, database: database, connectivity: connectivity),
      connectivity: connectivity,
      // T-21; AI assistance: docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md.
      availability: FirestoreAvailabilityService(
        auth: auth, database: database, connectivity: connectivity),
      drafts: UserDefaultsDraftStore(),
      // T-25a; AI assistance: docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.
      calendar: EventKitCalendarService(),
      // T-35; AI assistance: docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
      profiles: FirestoreProfileService(auth: auth, database: database, connectivity: connectivity),
      friends: FirestoreFriendService(auth: auth, database: database, connectivity: connectivity))
  }
}
