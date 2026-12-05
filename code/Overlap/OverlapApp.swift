import FirebaseCore
import OverlapCore
import SwiftUI

@main
struct OverlapApp: App {
  @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
  @StateObject private var backend: SessionStore
  private let services: AppServices

  init() {
    let useFakeServices = ProcessInfo.processInfo.arguments.contains("-useFakeServices")
    if !useFakeServices { AppDelegate.configureFirebaseIfAvailable() }
    // AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-firestore-sessions.md.
    var services = useFakeServices ? AppServices.fake() : AppServices.live()
    #if DEBUG
      // AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t24-ui-flows.md.
      if useFakeServices && ProcessInfo.processInfo.arguments.contains("-uiTestSession") {
        let fixture = Session(
          id: "ui-test-session", name: "Study group", code: "K7MQ2X", hostId: "ui-test-host",
          participantIds: ["ui-test-host"],
          grid: .standard(startDay: .now, timeZone: .current), createdAt: .now)
        // T-25a: `-fakeCalendarDenied` makes the fake calendar refuse access.
        let calendarDenied = ProcessInfo.processInfo.arguments.contains("-fakeCalendarDenied")
        services = .fake(
          database: FakeSessionDatabase(sessions: [fixture]),
          calendar: FakeCalendarService(granted: !calendarDenied))
      }
    #endif
    self.services = services
    _backend = StateObject(wrappedValue: SessionStore(authService: services.auth))
  }

  var body: some Scene {
    WindowGroup {
      RootView().environmentObject(backend).environment(\.services, services).tint(.primary)
        .preferredColorScheme(backend.colorScheme)
    }
  }
}

enum Route: Hashable {
  case start(Set<String>)
  case join(String)
  case session(id: String)
  case account, guide, compare
}

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-session-routing.md.
struct RootView: View {
  @EnvironmentObject private var backend: SessionStore
  @Environment(\.services) private var services
  @State private var busyCalendar: (userID: String, store: any DayMarksStore)?
  @State private var tab = 0
  @State private var path: [Route] = []
  @State private var showGuide = false
  @State private var invites = InviteRoutingState()
  @State private var suppressWelcomeForInvite = false
  // T-35: the signed-in user's name, and the first-time name prompt (AC-18). AI assistance:
  // Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
  @State private var profile: ProfileViewModel?
  /// UI tests that sign up pass `-skipNamePrompt`, so they reach Home as before.
  private var skipNamePrompt: Bool {
    #if DEBUG
      ProcessInfo.processInfo.arguments.contains("-skipNamePrompt")
    #else
      false
    #endif
  }
  private var showsNamePrompt: Bool { profile?.needsName == true && !skipNamePrompt }
  var body: some View {
    Group {
      if backend.currentUserID == nil {
        LoginView {
          if !suppressWelcomeForInvite { showGuide = true }
        }
      } else {
        NavigationStack(path: $path) {
          Group {
            if let services, let busyCalendar, busyCalendar.userID == backend.userID {
              // T-22; AI assistance: docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
              SignedInTabs(
                services: services, userID: backend.userID, busyStore: busyCalendar.store,
                path: $path, tab: $tab)
            } else {
              Text("home.unavailable")
            }
          }
          .navigationDestination(for: Route.self) { route in
            switch route {
            case .start(let friendIDs):
              if let services, let busyCalendar, busyCalendar.userID == backend.userID {
                StartSessionView(
                  services: services, userID: backend.userID, busyStore: busyCalendar.store,
                  friendIDs: friendIDs, onOpen: openSession)
              } else {
                Text("start.failure")
              }
            case .join(let code):
              if let services {
                JoinSessionView(
                  services: services, userID: backend.userID, initialCode: code, onJoin: openSession
                ).id(code)
              } else {
                Text("join.failure")
              }
            case .session(let id):
              if let services {
                // T-22; AI assistance: docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
                SessionView(services: services, userID: backend.userID, sessionID: id, path: $path)
                  .id(id)
              } else {
                Text("session.entry.failure")
              }
            case .account: AccountView()
            case .guide: GuideView()
            case .compare:
              CompareView(
                directory: AvailabilityServices.directory(
                  userID: backend.userID, email: backend.email ?? ""),
                currentUserID: backend.userID)
            }
          }
        }
        .id(backend.userID)
        .environment(profile)
        // The welcome guide waits until the user has a name, so the two never overlap.
        .sheet(
          isPresented: Binding(
            get: { showGuide && !showsNamePrompt }, set: { showGuide = $0 })
        ) { NavigationStack { GuideView() } }
        .fullScreenCover(isPresented: Binding(get: { showsNamePrompt }, set: { _ in })) {
          if let profile { NameSetupView(model: profile) }
        }
      }
    }
    .onChange(of: backend.currentUserID, initial: true) { _, value in
      busyCalendar = value.map {
        ($0, AvailabilityServices.busyStore(userID: $0, email: backend.email ?? ""))
      }
      profile = value.flatMap { uid in
        services.map { ProfileViewModel(userID: uid, services: $0) }
      }
      path = []
      tab = 0
      if value == nil {
        invites.clear()
        showGuide = false
        suppressWelcomeForInvite = false
      } else if let code = invites.takePendingInvite() {
        showGuide = false
        path = [.join(code)]
      }
    }
    .task(id: profile.map(ObjectIdentifier.init)) { await profile?.start() }
    .task(id: backend.currentUserID) {
      if backend.currentUserID != nil {
        await PushRegistration.register(requestPermission: false)
      }
    }
    .onOpenURL { url in
      if let code = invites.receive(url, isSignedIn: backend.currentUserID != nil) {
        tab = 0
        showGuide = false
        path = [.join(code)]
      } else if invites.pendingInviteCode != nil {
        suppressWelcomeForInvite = true
      }
    }
  }

  private func openSession(_ id: String) {
    Task { await PushRegistration.register(requestPermission: true) }
    if path.isEmpty { path = [.session(id: id)] } else { path[path.count - 1] = .session(id: id) }
  }
}
