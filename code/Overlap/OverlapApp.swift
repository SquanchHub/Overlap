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
        services = .fake(database: FakeSessionDatabase(sessions: [fixture]))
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
  case times(UUID)
  case best(UUID)
  case confirm(UUID, TimeSlot)
  case account, guide, compare
}

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-session-routing.md.
struct RootView: View {
  @EnvironmentObject private var backend: SessionStore
  @Environment(\.services) private var services
  @State private var tab = 0
  @State private var path: [Route] = []
  @State private var showGuide = false
  @State private var invites = InviteRoutingState()
  @State private var suppressWelcomeForInvite = false
  var body: some View {
    Group {
      if backend.currentUserID == nil {
        LoginView {
          if !suppressWelcomeForInvite { showGuide = true }
        }
      } else {
        NavigationStack(path: $path) {
          TabView(selection: $tab) {
            HomeView(path: $path, tab: $tab).tabItem { Label("Home", systemImage: "house") }.tag(0)
            FriendsView(path: $path).tabItem { Label("Friends", systemImage: "person.2") }.tag(1)
            SessionsView(path: $path).tabItem { Label("Sessions", systemImage: "calendar") }.tag(2)
            CalendarView(
              store: AvailabilityServices.marksStore(
                userID: backend.userID, email: backend.email ?? "")
            )
            .id(backend.userID)
            .tabItem {
              Label("calendar.tab", systemImage: "calendar.badge.checkmark")
            }.tag(3)
          }
          .navigationDestination(for: Route.self) { route in
            switch route {
            case .start:
              if let services {
                StartSessionView(services: services, userID: backend.userID, onOpen: openSession)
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
            case .times(let id): AvailabilityView(sessionID: id, path: $path)
            case .best(let id): BestTimesView(sessionID: id, path: $path)
            case .confirm(let id, let slot): ConfirmView(sessionID: id, slot: slot, path: $path)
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
        .sheet(isPresented: $showGuide) { NavigationStack { GuideView() } }
      }
    }
    .onChange(of: backend.currentUserID) { _, value in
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
    if path.isEmpty { path = [.session(id: id)] } else { path[path.count - 1] = .session(id: id) }
  }
}
