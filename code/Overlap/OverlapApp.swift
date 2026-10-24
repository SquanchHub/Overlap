import SwiftUI

@main
struct OverlapApp: App {
    @StateObject private var backend = SessionStore()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(backend).tint(.primary)
                .preferredColorScheme(backend.colorScheme)
        }
    }
}

enum Route: Hashable {
    case account, guide, start(Set<String>), times(UUID)
}

struct RootView: View {
    @EnvironmentObject private var backend: SessionStore
    @State private var path: [Route] = []
    @State private var tab = 0
    @State private var showGuide = false
    var body: some View {
        Group {
            if backend.email == nil {
                LoginView { showGuide = true }
            } else {
                NavigationStack(path: $path) {
                    Page {
                        Text("Overlap").font(.largeTitle.bold())
                        Text("Hi, \(backend.firstName).").foregroundStyle(.secondary)
                        Button("Start session") { path.append(.start([])) }.buttonStyle(ActionStyle())
                        Button("Account") { path.append(.account) }.frame(minHeight: 48)
                    }
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .account: AccountView()
                        case .guide: GuideView()
                        case .start(let friends): StartSessionView(friends: friends, path: $path)
                        case .times(let id): AvailabilityView(sessionID: id, path: $path)
                        }
                    }
                }
                .sheet(isPresented: $showGuide) { NavigationStack { GuideView() } }
            }
        }
        .onChange(of: backend.email) { _, value in if value == nil { path = []; tab = 0 } }
    }
}
