import OverlapCore
import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// Full-width time rows for one day. Free and not-free rows toggle; past rows are disabled.
struct DaySlotsView: View {
  var day: CalendarDate
  var rows: [SlotRow]
  var timeZone: TimeZone
  var onToggle: (Int) -> Void

  @Environment(\.locale) private var locale

  var body: some View {
    VStack(spacing: 8) {
      ForEach(rows) { row in
        let time = day.formattedTime(
          minuteOfDay: row.minuteOfDay, locale: locale, timeZone: timeZone)
        let label =
          HStack {
            Text(time).fontWeight(.semibold)
            Spacer()
            Label(title(row.state), systemImage: symbol(row.state)).font(.subheadline)
          }
          .foregroundStyle(Palette.ink)
          .padding(16)
          .frame(minHeight: 56)
          .background(background(row.state), in: RoundedRectangle(cornerRadius: 12))
          .overlay(
            RoundedRectangle(cornerRadius: 12).strokeBorder(
              row.state == .free ? Palette.ink : Palette.border,
              lineWidth: row.state == .free ? 2 : 1)
          )
          .contentShape(RoundedRectangle(cornerRadius: 12))
        // T-29: past rows are plain text, not disabled buttons, so they keep full contrast
        // (AC-16); the clock symbol and "Past" say why they can't be marked.
        Group {
          if row.state == .past {
            label
          } else {
            Button {
              onToggle(row.minuteOfDay)
            } label: {
              label
            }
            .buttonStyle(.plain)
          }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
          Text(verbatim: "\(dayText), \(time), ") + Text(title(row.state))
        )
        .accessibilityHint(row.state == .past ? Text(verbatim: "") : Text("calendar.slot.hint"))
        .accessibilityAddTraits(
          row.state == .past ? [] : row.state == .free ? [.isButton, .isSelected] : .isButton
        )
        .accessibilityIdentifier("calendar.slot.\(row.minuteOfDay)")
      }
    }
  }

  private var dayText: String {
    day.formatted({ $0.weekday(.wide).month(.wide).day() }, locale: locale, timeZone: timeZone)
  }

  private func title(_ state: SlotState) -> LocalizedStringKey {
    switch state {
    case .free: "calendar.slot.free"
    case .notFree: "calendar.slot.notFree"
    case .past: "calendar.slot.past"
    }
  }

  private func symbol(_ state: SlotState) -> String {
    switch state {
    case .free: "checkmark.circle.fill"
    case .notFree: "circle"
    case .past: "clock"
    }
  }

  private func background(_ state: SlotState) -> Color {
    switch state {
    case .free: Palette.ink.opacity(0.08)
    case .notFree: Palette.background
    case .past: Palette.surface
    }
  }
}
