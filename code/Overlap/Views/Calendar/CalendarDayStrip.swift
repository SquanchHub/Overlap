import OverlapCore
import SwiftUI

/// Every day of a month in one row that scrolls sideways, keeping the selected day in view.
struct CalendarDayStrip: View {
  var month: CalendarMonth
  var selectedDay: CalendarDate
  var today: CalendarDate
  var timeZone: TimeZone
  var badge: (CalendarDate) -> CalendarDayBadge
  var onSelectDay: (CalendarDate) -> Void

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          ForEach(month.days, id: \.self) { day in
            CalendarDayCell(
              day: day, isSelected: day == selectedDay, isToday: day == today, badge: badge(day),
              timeZone: timeZone, showsWeekday: true
            ) { onSelectDay(day) }
            .id(day)
          }
        }
        .padding(2)
      }
      .onAppear { proxy.scrollTo(selectedDay, anchor: .center) }
      .onChange(of: selectedDay) { _, day in
        withAnimation { proxy.scrollTo(day, anchor: .center) }
      }
      .onChange(of: month) { proxy.scrollTo(selectedDay, anchor: .center) }
    }
  }
}
