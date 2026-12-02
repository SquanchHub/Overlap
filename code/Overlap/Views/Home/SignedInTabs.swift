import OverlapCore
import SwiftUI

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

/// The signed-in tabs. Owns one `HomeViewModel`, so Home and the Sessions tab share a single
/// Firestore listener (design.md §4.7: keep listeners scoped to one session or the Home query).
struct SignedInTabs: View {
  @EnvironmentObject private var backend: SessionStore
  @State private var home: HomeViewModel
  private let busyStore: any DayMarksStore
  @Binding var path: [Route]
  @Binding var tab: Int

  init(
    services: AppServices, userID: String, busyStore: any DayMarksStore,
    path: Binding<[Route]>, tab: Binding<Int>
  ) {
    self.busyStore = busyStore
    _home = State(initialValue: HomeViewModel(userID: userID, services: services))
    _path = path
    _tab = tab
  }

  var body: some View {
    TabView(selection: $tab) {
      HomeView(model: home, path: $path, tab: $tab)
        .tabItem { Label("Home", systemImage: "house") }.tag(0)
      FriendsView(path: $path).tabItem { Label("Friends", systemImage: "person.2") }.tag(1)
      SessionsView(model: home, path: $path)
        .tabItem { Label("Sessions", systemImage: "calendar") }.tag(2)
      CalendarView(
        freeStore: AvailabilityServices.marksStore(
          userID: backend.userID, email: backend.email ?? ""),
        busyStore: busyStore
      )
      .id(backend.userID)
      .tabItem { Label("calendar.tab", systemImage: "calendar.badge.checkmark") }.tag(3)
    }
    .task { await home.start() }
  }
}
