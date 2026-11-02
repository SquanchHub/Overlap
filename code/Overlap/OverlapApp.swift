import SwiftUI
import FirebaseCore

@main
struct OverlapApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var backend = SessionStore()

    init() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(backend).tint(.primary)
                .preferredColorScheme(backend.colorScheme)
        }
    }
}

enum Route: Hashable {
    case start(Set<String>), join(String), times(UUID), best(UUID), confirm(UUID, TimeSlot), account, guide
}

struct RootView: View {
    @EnvironmentObject private var backend: SessionStore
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
                    }
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .start(let friends): StartSessionView(friends: friends, path: $path)
                        case .join(let code): JoinSessionView(initialCode: code, path: $path, tab: $tab)
                        case .times(let id): AvailabilityView(sessionID: id, path: $path)
                        case .best(let id): BestTimesView(sessionID: id, path: $path)
                        case .confirm(let id, let slot): ConfirmView(sessionID: id, slot: slot, path: $path)
                        case .account: AccountView()
                        case .guide: GuideView()
                        }
                    }
                }
                .sheet(isPresented: $showGuide) { NavigationStack { GuideView() } }
            }
        }
        .onChange(of: backend.currentUserID) { _, value in if value == nil { path = []; tab = 0 } }
        .onOpenURL { url in
            guard url.scheme == "overlap", url.host == "join", let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "code" })?.value else { return }
            path = [.join(code)]
        }
    }
}
