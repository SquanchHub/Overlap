import FirebaseCore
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
    let services = useFakeServices ? AppServices.fake() : AppServices.live()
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
  case times(UUID)
  case best(UUID)
  case confirm(UUID, TimeSlot)
  case account, guide, compare
}

struct RootView: View {
  @EnvironmentObject private var backend: SessionStore
  @Environment(\.services) private var services
  @State private var tab = 0
  @State private var path: [Route] = []
  @State private var showGuide = false
  var body: some View {
    Group {
      if backend.currentUserID == nil {
        LoginView { showGuide = true }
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
                StartSessionView(services: services, userID: backend.userID)
              } else {
                Text("start.failure")
              }
            case .join(let code):
              if let services {
                JoinSessionView(services: services, userID: backend.userID, initialCode: code)
              } else {
                Text("join.failure")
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
        .sheet(isPresented: $showGuide) { NavigationStack { GuideView() } }
      }
    }
    .onChange(of: backend.currentUserID) { _, value in
      if value == nil {
        path = []
        tab = 0
      }
    }
    .onOpenURL { url in
      guard url.scheme == "overlap", url.host == "join",
        let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(
          where: { $0.name == "code" })?.value
      else { return }
      path = [.join(code)]
    }
  }
}
