import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

/// The upcoming-session rows shared by Home and the Sessions tab, with the offline banner,
/// loading, error, and empty states (design.md §2.2 Home, §4.6).
struct UpcomingSessionsList: View {
  let model: HomeViewModel
  @Binding var path: [Route]
  /// Home shows the first few; the Sessions tab shows them all.
  var limit: Int?

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if !model.isOnline {
        Note(text: String(localized: "home.offline"), symbol: "wifi.slash")
          .accessibilityIdentifier("home.offline")
      }
      if let error = model.errorMessage {
        Note(text: error, symbol: "exclamationmark.circle").accessibilityIdentifier("home.error")
      }
      if model.isLoading {
        ProgressView().frame(maxWidth: .infinity).accessibilityIdentifier("home.loading")
      } else if model.sessions.isEmpty && model.errorMessage == nil {
        Card { Text("home.empty").foregroundStyle(Palette.secondaryInk) }
          .accessibilityIdentifier("home.empty")
      }
      ForEach(limit.map { Array(model.sessions.prefix($0)) } ?? model.sessions) { session in
        Button {
          path.append(.session(id: session.id))
        } label: {
          UpcomingSessionRow(session: session, isHost: session.hostId == model.currentUserID)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.row.\(session.id)")
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("home.list")
  }
}
