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
    case account, guide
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
                        Button("Account") { path.append(.account) }.frame(minHeight: 48)
                    }
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .account: AccountView()
                        case .guide: GuideView()
                        }
                    }
                }
                .sheet(isPresented: $showGuide) { NavigationStack { GuideView() } }
            }
        }
        .onChange(of: backend.email) { _, value in if value == nil { path = []; tab = 0 } }
    }
}
