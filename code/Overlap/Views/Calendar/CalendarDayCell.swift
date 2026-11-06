import OverlapCore
import SwiftUI

/// One tappable day, used by the day strip and the month grid.
struct CalendarDayCell: View {
  var day: CalendarDate
  var isSelected: Bool
  var isToday: Bool
  var badge: CalendarDayBadge
  var timeZone: TimeZone
  var showsWeekday: Bool
  var action: () -> Void

  @Environment(\.locale) private var locale

  var body: some View {
    Button(action: action) {
      VStack(spacing: 4) {
        if showsWeekday {
          Text(day.formatted({ $0.weekday(.abbreviated) }, locale: locale, timeZone: timeZone))
        }
        Text(day.formatted({ $0.day() }, locale: locale, timeZone: timeZone))
          .font(showsWeekday ? .title3 : .body)
          .fontWeight(isSelected ? .bold : .regular)
        // Today is underlined and marked days get a dot, so neither relies on color.
        Capsule().frame(width: 18, height: 3).opacity(isToday ? 1 : 0)
        Circle().frame(width: 6, height: 6).opacity(isMarked ? 1 : 0)
      }
      .foregroundStyle(Palette.ink)
      .frame(minWidth: 48, minHeight: showsWeekday ? 60 : 48)
      .padding(showsWeekday ? 8 : 0)
      .background(
        isSelected ? Palette.surface : Palette.background, in: RoundedRectangle(cornerRadius: 12)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 12).strokeBorder(
          isSelected ? Palette.ink : Palette.border, lineWidth: isSelected ? 2 : 1)
      )
      .contentShape(RoundedRectangle(cornerRadius: 12))
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibilityText)
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityIdentifier("calendar.day.\(day.isoString)")
  }

  private var isMarked: Bool {
    switch badge {
    case .none: false
    case .marked, .overlap: true
    }
  }

  private var accessibilityText: Text {
    var text = Text(
      day.formatted(
        { $0.weekday(.wide).month(.wide).day().year() }, locale: locale, timeZone: timeZone))
    if isToday { text = text + Text(verbatim: ", ") + Text("calendar.day.today") }
    switch badge {
    case .none: break
    case .marked(let count):
      text = text + Text(verbatim: ", ") + Text("calendar.day.marked \(count)")
    case .overlap(let count):
      text = text + Text(verbatim: ", ") + Text("compare.day.overlap \(count)")
    }
    return text
  }
}
