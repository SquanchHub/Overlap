import Foundation
import Observation
import OverlapCore

// T-29 (the "You" note): Claude Code (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// One account that can be picked on the Compare screen.
struct ComparePerson: Identifiable, Equatable {
  var id: String
  var email: String
  var isYou: Bool
  var hasMarks: Bool
}

/// One hour on the selected day, combined across the selected people.
struct CompareRow: Identifiable, Equatable {
  var overlap: SlotOverlap
  var isPast: Bool
  /// Labels of the people free in this slot, in the People list's order.
  var freeLabels: [String]
  var id: Int { overlap.minuteOfDay }
}

/// State for the Compare screen (T-17): who is compared, which day is shown, and the combined
/// availability for that day. See design.md §2.6 and §3.
@MainActor
@Observable
final class CompareViewModel {
  enum LoadState: Equatable { case loading, loaded, failed }

  private(set) var loadState: LoadState = .loading
  private(set) var people: [ComparePerson] = []
  private(set) var selectedIDs: [String] = []
  private(set) var displayedMonth: CalendarMonth
  private(set) var selectedDay: CalendarDate
  private(set) var today: CalendarDate
  private(set) var timeZone: TimeZone
  /// Bumped by Try Again; the view restarts `start()` when it changes.
  private(set) var attempt = 0

  let currentUserID: String

  private var records: [String: UserAvailability] = [:]
  private var now: Date
  @ObservationIgnored private let directory: any AvailabilityDirectory
  @ObservationIgnored private let slotMinutes: [Int]
  @ObservationIgnored private var hasChosenDefaultSelection = false

  /// Stores only its arguments; loading starts in `start()` (see design.md §1).
  init(
    directory: any AvailabilityDirectory, currentUserID: String, now: Date, timeZone: TimeZone,
    slotMinutes: [Int] = CalendarSlots.hourlyNineToNine
  ) {
    let today = CalendarDate(now, in: timeZone)
    self.directory = directory
    self.currentUserID = currentUserID
    self.slotMinutes = slotMinutes
    self.now = now
    self.timeZone = timeZone
    self.today = today
    displayedMonth = CalendarMonth(containing: today)
    selectedDay = today
  }

  /// Listens for saved availability until the view disappears or the stream fails.
  func start() async {
    if people.isEmpty { loadState = .loading }
    do {
      for try await list in directory.allAvailability() {
        receive(list)
      }
      // A stream that ends without an error (as the fake one does) still counts as loaded.
      if loadState == .loading { receive([]) }
    } catch {
      if !(error is CancellationError) { loadState = .failed }
    }
  }

  func retryTapped() {
    loadState = .loading
    attempt += 1
  }

  // MARK: People

  func toggle(personID: String) {
    if selectedIDs.contains(personID) {
      selectedIDs.removeAll { $0 == personID }
    } else if people.contains(where: { $0.id == personID }) {
      selectedIDs = people.map(\.id).filter { selectedIDs.contains($0) || $0 == personID }
    }
  }

  func isSelected(_ person: ComparePerson) -> Bool {
    selectedIDs.contains(person.id)
  }

  /// Selected people with no marks on any day, who count as not free everywhere.
  var unmarkedSelection: [ComparePerson] {
    people.filter { isSelected($0) && !$0.hasMarks }
  }

  func label(for person: ComparePerson) -> String {
    person.isYou ? String(localized: "compare.you") : person.email
  }

  /// The note under the list for a selected person with no marks. "You" needs its own
  /// sentence, because "You hasn't …, so they count" isn't English (T-29).
  func noMarksNote(for person: ComparePerson) -> String {
    person.isYou
      ? String(localized: "compare.noMarks.you")
      : String(localized: "compare.noMarks \(person.email)")
  }

  // MARK: Day

  var rows: [CompareRow] {
    let labels = Dictionary(uniqueKeysWithValues: people.map { ($0.id, label(for: $0)) })
    return AvailabilityComparison.compare(
      day: selectedDay, minutes: slotMinutes, userIDs: selectedIDs, records: records
    ).map { overlap in
      CompareRow(
        overlap: overlap,
        isPast: CalendarSlots.isPast(
          day: selectedDay, minuteOfDay: overlap.minuteOfDay, now: now, in: timeZone),
        freeLabels: overlap.freeUserIDs.compactMap { labels[$0] })
    }
  }

  /// A dot on days with at least one hour when everyone selected is free.
  func badge(for day: CalendarDate) -> CalendarDayBadge {
    let count = AvailabilityComparison.fullOverlapCount(
      day: day, minutes: slotMinutes, userIDs: selectedIDs, records: records)
    return count > 0 ? .overlap(count: count) : .none
  }

  func showPreviousMonth() { show(displayedMonth.previous) }

  func showNextMonth() { show(displayedMonth.next) }

  func showToday() { select(day: today) }

  func select(day: CalendarDate) {
    selectedDay = day
    displayedMonth = CalendarMonth(containing: day)
  }

  /// Moves `today` forward. A selection on the old today follows it; any other selection stays.
  func updateClock(now: Date, timeZone: TimeZone) {
    let oldToday = today
    self.now = now
    self.timeZone = timeZone
    today = CalendarDate(now, in: timeZone)
    if selectedDay == oldToday, today != oldToday { select(day: today) }
  }

  // MARK: Private

  private func show(_ month: CalendarMonth) {
    guard month != displayedMonth else { return }
    displayedMonth = month
    selectedDay = month.defaultSelection(today: today)
  }

  private func receive(_ list: [UserAvailability]) {
    records = Dictionary(list.map { ($0.userId, $0) }, uniquingKeysWith: { first, _ in first })
    people = list.map {
      ComparePerson(
        id: $0.userId, email: $0.email, isYou: $0.userId == currentUserID, hasMarks: !$0.isEmpty)
    }
    .sorted { left, right in
      if left.isYou != right.isYou { return left.isYou }
      return left.email.localizedCaseInsensitiveCompare(right.email) == .orderedAscending
    }
    if hasChosenDefaultSelection {
      // Keep the user's choice; drop people whose documents disappeared.
      selectedIDs = people.map(\.id).filter { selectedIDs.contains($0) }
    } else if !people.isEmpty {
      selectedIDs = people.map(\.id)
      hasChosenDefaultSelection = true
    }
    loadState = .loaded
  }
}
