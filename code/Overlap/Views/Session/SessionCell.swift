import OverlapCore
import SwiftUI

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-pick-time.md.
// T-29 (started slots say so): docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// What one slot shows, shared by the grid and the day list (design.md §2.3).
struct SessionCellState: Equatable {
  var mode: SessionViewModel.Mode
  var isSelected: Bool
  var count: Int
  var participantCount: Int
  var isFinal: Bool
  var hasStarted: Bool
  var canPick: Bool = false

  var fill: Color {
    switch mode {
    case .mine: Color(isSelected ? "SlotSelected" : "SlotEmpty")
    case .group:
      Color("Heat\(HeatLevel.level(count: count, participantCount: participantCount))")
    }
  }

  /// "available", "not available", or "3 of 5 free", plus ", final time" and, for a Group slot
  /// that is dimmed because it has started, ", already started" (QR-01).
  var status: String {
    switch mode {
    case .mine:
      isSelected
        ? String(localized: "session.cell.available")
        : String(localized: "session.cell.notAvailable")
    case .group:
      String(localized: "session.cell.free \(count) \(participantCount)")
        + (isFinal ? String(localized: "session.cell.final") : "")
        + (hasStarted ? String(localized: "session.cell.started") : "")
    }
  }
}

/// A 48 × 48 pt grid cell. Every state shows a symbol or text, so it works without color (QR-01).
struct SessionCell: View {
  let state: SessionCellState
  let description: String
  let action: () -> Void

  var body: some View {
    if state.mode == .mine {
      Button(action: action) { face }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(description), \(state.status)"))
        .accessibilityAddTraits(state.isSelected ? .isSelected : [])
        .accessibilityHint(Text("session.cell.toggleHint"))
    } else if state.canPick {
      Button(action: action) { face }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(description), \(state.status)"))
        .accessibilityHint(Text("session.final.pickHint"))
    } else {
      face
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(description), \(state.status)"))
    }
  }

  private var dimmed: Bool { state.mode == .group && state.hasStarted }

  private var face: some View {
    ZStack {
      // A started Group slot fades only its fill, so its text keeps full contrast, and shows a
      // clock so the fading isn't the only sign (T-29, QR-01, AC-16).
      RoundedRectangle(cornerRadius: 8).fill(dimmed ? state.fill.opacity(0.4) : state.fill)
      switch state.mode {
      case .mine:
        if state.isSelected {
          Image(systemName: "checkmark").font(.body.weight(.bold))
        }
      case .group:
        VStack(spacing: 0) {
          if state.isFinal {
            Image(systemName: "star.fill").font(.caption2)
          } else if dimmed {
            Image(systemName: "clock").font(.caption2)
          }
          Text(verbatim: "\(state.count)/\(state.participantCount)")
            .font(.caption.weight(.semibold).monospacedDigit())
        }
      }
    }
    .frame(minWidth: 48, minHeight: 48)
    .overlay {
      RoundedRectangle(cornerRadius: 8).strokeBorder(
        state.isFinal ? Color("FinalBorder") : Color("SlotBorder"),
        lineWidth: state.isFinal ? 3 : (state.mode == .mine && !state.isSelected ? 1 : 0))
    }
    .foregroundStyle(.primary)
    .contentShape(Rectangle())
  }
}
