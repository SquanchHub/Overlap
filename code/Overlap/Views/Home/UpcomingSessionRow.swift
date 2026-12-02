import OverlapCore
import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

/// One upcoming session on Home or the Sessions tab (design.md §2.2 Home): name, dates,
/// a Host label for the host, and the final time once it is set (AC-15).
struct UpcomingSessionRow: View {
  let session: Session
  let isHost: Bool

  var body: some View {
    let text = HomeRowText(session: session)
    Card {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .top) {
          name
          Spacer()
          if isHost { hostBadge }
        }
        VStack(alignment: .leading, spacing: 8) {
          name
          if isHost { hostBadge }
        }
      }
      Text(verbatim: text.dateRange).font(.subheadline).foregroundStyle(Palette.secondaryInk)
      if let final = text.finalTime {
        Label(String(localized: "home.row.final \(final)"), systemImage: "star.fill")
          .font(.subheadline.weight(.semibold))
      }
    }
    .foregroundStyle(.primary)
    .accessibilityElement(children: .combine)
  }

  private var name: some View {
    Text(verbatim: session.name).font(.headline)
  }

  private var hostBadge: some View {
    Text("home.row.host").font(.caption.weight(.semibold))
      .padding(.horizontal, 9).padding(.vertical, 5)
      .overlay(Capsule().strokeBorder(Palette.border))
  }
}
