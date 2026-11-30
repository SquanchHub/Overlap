import OverlapCore
import SwiftUI

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-pick-time.md.
// T-29 (scrolls with the whole Session page): docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// The slots of a session at accessibility text sizes: a row of day buttons, then one
/// full-width row per slot of that day, so text is never clipped (design.md §2.3, AC-16).
/// It has no scroll view of its own: `SessionView` scrolls it together with the header and
/// the bottom bar, so nothing is pinned over the slots at large text sizes (T-29).
struct SessionDayListView: View {
  let formatter: SessionGridFormatter
  let state: (Int) -> SessionCellState
  let onTap: (Int) -> Void
  @State private var day: Int

  init(
    formatter: SessionGridFormatter, state: @escaping (Int) -> SessionCellState,
    onTap: @escaping (Int) -> Void
  ) {
    self.formatter = formatter
    self.state = state
    self.onTap = onTap
    _day = State(initialValue: formatter.initialDay(now: .now))
  }

  private var grid: GridSpec { formatter.grid }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      ScrollView(.horizontal) {
        HStack(spacing: 8) {
          ForEach(0..<grid.dayCount, id: \.self) { index in
            Button {
              day = index
            } label: {
              VStack {
                Text(verbatim: formatter.weekday(day: index))
                Text(verbatim: formatter.dayOfMonth(day: index)).bold()
              }
              .padding(12)
              .frame(minWidth: 48, minHeight: 48)
              .overlay {
                RoundedRectangle(cornerRadius: 12).strokeBorder(
                  index == day ? Palette.ink : Palette.border, lineWidth: index == day ? 2 : 1)
              }
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(index == day ? .isSelected : [])
            .accessibilityIdentifier("session.day.\(index)")
          }
        }
        .padding(2)
      }
      ForEach(0..<grid.slotsPerDay, id: \.self) { row in
        let slot = grid.slotIndex(day: day, slotOfDay: row)
        let cell = state(slot)
        let content = HStack {
          Text(verbatim: formatter.time(slotOfDay: row)).bold()
          Spacer(minLength: 12)
          Text(verbatim: cell.status).multilineTextAlignment(.trailing)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(cell.fill, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color("SlotBorder")) }
        .foregroundStyle(.primary)
        Group {
          if cell.mode == .mine || cell.canPick {
            Button {
              onTap(slot)
            } label: {
              content
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(cell.isSelected ? .isSelected : [])
            .accessibilityHint(
              Text(
                LocalizedStringKey(
                  cell.mode == .mine ? "session.cell.toggleHint" : "session.final.pickHint")))
          } else {
            content.accessibilityElement(children: .combine)
          }
        }
        .accessibilityLabel(Text(verbatim: "\(formatter.slotDescription(slot)), \(cell.status)"))
        .accessibilityIdentifier("session.cell.\(slot)")
      }
    }
    .padding(16)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("session.grid")
  }
}
