import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

// The Friends tab stays mock UI in M3 (design.md §4.9). Its list came from the phone-only
// sessions T-22 removed, so it shows only the empty state; people join with a code or invite
// link. AI assistance: Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
struct FriendsView: View {
  @Binding var path: [Route]

  var body: some View {
    Page {
      Text("Friends").font(.largeTitle.bold())
      Text("Plan again with people from your sessions.").foregroundStyle(Palette.secondaryInk)
      Card {
        Label("No friends yet", systemImage: "person.2").font(.headline)
        Text("friends.empty").font(.subheadline).foregroundStyle(Palette.secondaryInk)
      }
      Button("Start a session") { path.append(.start([])) }.buttonStyle(ActionStyle())
    }
  }
}
