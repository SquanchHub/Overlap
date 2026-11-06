import OverlapCore
import SwiftUI

/// A month as a 7-column grid whose weeks start on `firstWeekday`. Exactly 384 pt wide.
struct CalendarMonthView: View {
  var month: CalendarMonth
  var selectedDay: CalendarDate
  var today: CalendarDate
  var firstWeekday: Int
  var timeZone: TimeZone
  var badge: (CalendarDate) -> CalendarDayBadge
  var onSelectDay: (CalendarDate) -> Void

  @Environment(\.locale) private var locale

  var body: some View {
    Grid(horizontalSpacing: 8, verticalSpacing: 8) {
      GridRow {
        ForEach(MonthGrid.weekdayOrder(firstWeekday: firstWeekday), id: \.self) { weekday in
          Text(weekdaySymbols[weekday - 1]).font(.caption.weight(.semibold))
            .frame(width: 48)
            .accessibilityHidden(true)
        }
      }
      ForEach(
        Array(MonthGrid.weeks(of: month, firstWeekday: firstWeekday).enumerated()), id: \.offset
      ) {
        _, week in
        GridRow {
          ForEach(0..<7, id: \.self) { column in
            if let day = week[column] {
              CalendarDayCell(
                day: day, isSelected: day == selectedDay, isToday: day == today, badge: badge(day),
                timeZone: timeZone, showsWeekday: false
              ) { onSelectDay(day) }
            } else {
              // Days outside the month stay blank rather than gray, to keep text contrast.
              Color.clear.frame(width: 48, height: 48).accessibilityHidden(true)
            }
          }
        }
      }
    }
  }

  private var weekdaySymbols: [String] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = locale
    return calendar.shortWeekdaySymbols
  }
}
