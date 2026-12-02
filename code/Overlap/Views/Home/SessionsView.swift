import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

// T-22: lists every upcoming Firestore session through the same `HomeViewModel` as Home.
// AI assistance: Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
struct SessionsView: View {
  let model: HomeViewModel
  @Binding var path: [Route]

  var body: some View {
    Page {
      Text("My sessions").font(.largeTitle.bold())
      Text("sessions.subtitle").foregroundStyle(Palette.secondaryInk)
      UpcomingSessionsList(model: model, path: $path)
      Button("Join another") { path.append(.join("")) }.buttonStyle(ActionStyle(primary: false))
      Button("Start a session") { path.append(.start([])) }.buttonStyle(ActionStyle())
    }
  }
}
