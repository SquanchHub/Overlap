/// What a day cell shows about the marks on that day.
enum CalendarDayBadge: Equatable {
  case none
  case marked(count: Int)
  /// On the Compare screen: hours when everyone compared is free (T-17).
  case overlap(count: Int)
}
