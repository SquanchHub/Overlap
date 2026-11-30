import OverlapCore
import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

/// The slots of a session at standard text sizes: day headers across, times down
/// (design.md §2.3). The days scroll sideways and open on today's column; the time column
/// stays pinned on the left so every row keeps its label.
struct SessionGridView: View {
  let formatter: SessionGridFormatter
  let state: (Int) -> SessionCellState
  let onTap: (Int) -> Void

  private var grid: GridSpec { formatter.grid }
  private let cellSize: CGFloat = 48
  private let headerHeight: CGFloat = 48
  private let spacing: CGFloat = 8

  var body: some View {
    ScrollView(.vertical) {
      HStack(alignment: .top, spacing: spacing) {
        VStack(alignment: .trailing, spacing: spacing) {
          Color.clear.frame(width: 1, height: headerHeight)
          ForEach(0..<grid.slotsPerDay, id: \.self) { row in
            Text(verbatim: formatter.time(slotOfDay: row))
              .font(.caption.monospacedDigit())
              .foregroundStyle(Palette.secondaryInk)
              .lineLimit(1)
              .fixedSize()
              .frame(height: cellSize)
          }
        }
        .accessibilityHidden(true)
        ScrollViewReader { proxy in
          ScrollView(.horizontal) {
            Grid(horizontalSpacing: spacing, verticalSpacing: spacing) {
              GridRow {
                ForEach(0..<grid.dayCount, id: \.self) { day in
                  VStack(spacing: 2) {
                    Text(verbatim: formatter.weekday(day: day)).font(.caption)
                    Text(verbatim: formatter.dayOfMonth(day: day)).font(.headline)
                  }
                  .lineLimit(1)
                  .frame(width: cellSize, height: headerHeight)
                  .accessibilityElement(children: .combine)
                  .accessibilityAddTraits(.isHeader)
                  .id(day)
                }
              }
              ForEach(0..<grid.slotsPerDay, id: \.self) { row in
                GridRow {
                  ForEach(0..<grid.dayCount, id: \.self) { day in
                    let slot = grid.slotIndex(day: day, slotOfDay: row)
                    SessionCell(
                      state: state(slot), description: formatter.slotDescription(slot)
                    ) { onTap(slot) }
                    .frame(width: cellSize, height: cellSize)
                    .accessibilityIdentifier("session.cell.\(slot)")
                  }
                }
              }
            }
            .padding(.trailing, 16)
          }
          .onAppear {
            let day = formatter.initialDay(now: .now)
            if day > 0 { proxy.scrollTo(day, anchor: .leading) }
          }
        }
      }
      .padding(.leading, 16)
      .padding(.vertical, 8)
    }
    .accessibilityIdentifier("session.grid")
  }
}
