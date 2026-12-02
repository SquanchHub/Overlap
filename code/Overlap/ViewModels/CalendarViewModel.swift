import Foundation
import Observation
import OverlapCore

/// State for the calendar screen: which month and day are shown, and the marks on that day.
@MainActor
@Observable
final class CalendarViewModel {
  private(set) var displayedMonth: CalendarMonth
  private(set) var selectedDay: CalendarDate
  private(set) var today: CalendarDate
  private(set) var timeZone: TimeZone

  var isBusyMode: Bool
  private let freeStore: any DayMarksStore
  private let busyStore: (any DayMarksStore)?
  private var store: any DayMarksStore { isBusyMode ? busyStore ?? freeStore : freeStore }
  private let freeSlotMinutes: [Int]
  private var slotMinutes: [Int] {
    isBusyMode ? Array(stride(from: 480, to: 1320, by: 30)) : freeSlotMinutes
  }
  private var now: Date
  // Bumped on every write so views refresh even when the store isn't observable.
  private var revision = 0

  init(
    store: any DayMarksStore, now: Date, timeZone: TimeZone,
    slotMinutes: [Int] = CalendarSlots.hourlyNineToNine, busyStore: (any DayMarksStore)? = nil
  ) {
    let today = CalendarDate(now, in: timeZone)
    freeStore = store
    self.busyStore = busyStore
    isBusyMode = busyStore != nil
    // AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-stable-slot-identifiers.md.
    self.freeSlotMinutes = Set(slotMinutes.filter { (0..<1440).contains($0) }).sorted()
    self.now = now
    self.timeZone = timeZone
    self.today = today
    displayedMonth = CalendarMonth(containing: today)
    selectedDay = today
  }

  var rows: [SlotRow] {
    let marked = marks
    return slotMinutes.map { minute in
      let state: SlotState =
        CalendarSlots.isPast(day: selectedDay, minuteOfDay: minute, now: now, in: timeZone)
        ? .past : marked.contains(minute) ? .free : .notFree
      return SlotRow(minuteOfDay: minute, state: state)
    }
  }

  var bulkAction: CalendarSlots.BulkAction {
    CalendarSlots.bulkAction(marked: marks, open: openMinutes)
  }

  /// Where marks are being saved, when the store reports it (T-17); otherwise `.localOnly`.
  var syncStatus: MarksSyncStatus {
    (store as? any MarksSyncReporting)?.syncStatus ?? .localOnly
  }

  var canRetrySync: Bool {
    syncStatus == .failed && store is any MarksSyncRetrying
  }

  func retrySync() {
    guard canRetrySync else { return }
    (store as? any MarksSyncRetrying)?.retrySync()
  }

  func badge(for day: CalendarDate) -> CalendarDayBadge {
    _ = revision
    let count = store.marks(on: day).count
    return count > 0 ? .marked(count: count) : .none
  }

  func showPreviousMonth() { show(displayedMonth.previous) }

  func showNextMonth() { show(displayedMonth.next) }

  func showToday() { select(day: today) }

  func select(day: CalendarDate) {
    selectedDay = day
    displayedMonth = CalendarMonth(containing: day)
  }

  /// Marks or unmarks one slot on the selected day. Ignores past slots and unlisted minutes.
  func toggle(minuteOfDay: Int) {
    guard slotMinutes.contains(minuteOfDay),
      !CalendarSlots.isPast(day: selectedDay, minuteOfDay: minuteOfDay, now: now, in: timeZone)
    else { return }
    // AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-slot-selection.md.
    var day = store.calendarDay(on: selectedDay)
    day.setAvailable(!day.availableMinutes.contains(minuteOfDay), at: minuteOfDay)
    write(day.availableMinutes)
  }

  func performBulkAction() {
    let open = openMinutes
    let action = CalendarSlots.bulkAction(marked: marks, open: open)
    write(CalendarSlots.applying(action, to: marks, open: open))
  }

  /// Moves `today` forward. A selection on the old today follows it; any other selection stays.
  func updateClock(now: Date, timeZone: TimeZone) {
    let oldToday = today
    self.now = now
    self.timeZone = timeZone
    today = CalendarDate(now, in: timeZone)
    if selectedDay == oldToday, today != oldToday { select(day: today) }
  }

  private var marks: Set<Int> {
    _ = revision
    return store.marks(on: selectedDay)
  }

  private var openMinutes: [Int] {
    CalendarSlots.openMinutes(day: selectedDay, minutes: slotMinutes, now: now, in: timeZone)
  }

  private func show(_ month: CalendarMonth) {
    guard month != displayedMonth else { return }
    displayedMonth = month
    selectedDay = month.defaultSelection(today: today)
  }

  private func write(_ minutes: Set<Int>) {
    store.setDay(CalendarDay(date: selectedDay, availableMinutes: minutes))
    revision += 1
  }
}
