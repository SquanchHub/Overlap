import OverlapCore
import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// One row per hour on the selected day, showing how many of the selected people are free
/// (T-17). Full and partial overlap differ by symbol, words, and border, not just color.
struct OverlapSlotsView: View {
  var day: CalendarDate
  var rows: [CompareRow]
  var timeZone: TimeZone

  @Environment(\.locale) private var locale

  var body: some View {
    VStack(spacing: 8) {
      ForEach(rows) { row in
        let time = day.formattedTime(
          minuteOfDay: row.overlap.minuteOfDay, locale: locale, timeZone: timeZone)
        VStack(alignment: .leading, spacing: 6) {
          ViewThatFits(in: .horizontal) {
            HStack {
              Text(time).fontWeight(.semibold)
              Spacer()
              summary(row)
            }
            VStack(alignment: .leading, spacing: 4) {
              Text(time).fontWeight(.semibold)
              summary(row)
            }
          }
          if !row.freeLabels.isEmpty {
            Text(row.freeLabels.formatted(.list(type: .and)))
              .font(.footnote).foregroundStyle(Palette.secondaryInk)
              .fixedSize(horizontal: false, vertical: true)
          }
        }
        .foregroundStyle(Palette.ink)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .background(background(row.overlap.level), in: RoundedRectangle(cornerRadius: 12))
        .overlay(border(row.overlap.level))
        .opacity(row.isPast ? 0.55 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(row, time: time))
        .accessibilityIdentifier("compare.slot.\(row.overlap.minuteOfDay)")
      }
    }
  }

  private func summary(_ row: CompareRow) -> some View {
    Label(title(row), systemImage: row.isPast ? "clock" : row.overlap.level.symbol)
      .font(.subheadline)
  }

  private func title(_ row: CompareRow) -> String {
    let counts = countText(row.overlap)
    return row.isPast ? String(localized: "compare.slot.past \(counts)") : counts
  }

  private func countText(_ overlap: SlotOverlap) -> String {
    switch overlap.level {
    case .full: String(localized: "compare.level.full")
    case .none: String(localized: "compare.level.none")
    case .partial:
      String(localized: "compare.slot.count \(overlap.freeCount) \(overlap.totalCount)")
    }
  }

  private func accessibilityText(_ row: CompareRow, time: String) -> Text {
    let dayText = day.formatted(
      { $0.weekday(.wide).month(.wide).day() }, locale: locale, timeZone: timeZone)
    let free = row.freeLabels.isEmpty ? "" : ": \(row.freeLabels.formatted(.list(type: .and)))"
    return Text(verbatim: "\(dayText), \(time), \(title(row))\(free)")
  }

  private func background(_ level: OverlapLevel) -> Color {
    switch level {
    case .full: Palette.ink.opacity(0.16)
    case .partial: Palette.ink.opacity(0.06)
    case .none: Palette.background
    }
  }

  @ViewBuilder private func border(_ level: OverlapLevel) -> some View {
    let shape = RoundedRectangle(cornerRadius: 12)
    switch level {
    case .full: shape.strokeBorder(Palette.ink, lineWidth: 2.5)
    case .partial:
      shape.strokeBorder(Palette.ink, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
    case .none: shape.strokeBorder(Palette.border, lineWidth: 1)
    }
  }
}
