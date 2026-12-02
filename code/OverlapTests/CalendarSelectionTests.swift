import Foundation
import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-slot-selection.md.
@MainActor struct CalendarSelectionTests {
  private let zone = TimeZone(identifier: "America/Chicago")!
  private let now = ISO8601DateFormatter().date(from: "2026-11-09T14:00:00Z")!

  @Test func repeatedTapsSelectThenDeselectOnlyThatSlot() {
    let store = InMemoryDayMarksStore()
    let model = CalendarViewModel(store: store, now: now, timeZone: zone)
    model.toggle(minuteOfDay: 540)
    model.toggle(minuteOfDay: 600)
    #expect(store.marks(on: model.selectedDay) == [540, 600])
    model.toggle(minuteOfDay: 540)
    #expect(store.marks(on: model.selectedDay) == [600])
  }

  @Test func busyAndFreeMarksStayIndependent() {
    let free = InMemoryDayMarksStore()
    let busy = InMemoryDayMarksStore()
    let model = CalendarViewModel(store: free, now: now, timeZone: zone, busyStore: busy)
    let day = model.selectedDay
    free.setMarks([540], on: day)
    #expect(model.isBusyMode)
    model.toggle(minuteOfDay: 600)
    #expect(busy.marks(on: day) == [600])
    #expect(free.marks(on: day) == [540])
    model.isBusyMode = false
    model.toggle(minuteOfDay: 540)
    #expect(free.marks(on: day).isEmpty)
    #expect(busy.marks(on: day) == [600])
  }

  @Test func pastAndUnlistedMinutesDoNotWrite() {
    let store = InMemoryDayMarksStore()
    let model = CalendarViewModel(store: store, now: now, timeZone: zone)
    model.toggle(minuteOfDay: 541)
    model.toggle(minuteOfDay: -1)
    model.select(day: model.today.adding(days: -1))
    model.toggle(minuteOfDay: 540)
    #expect(store.markedDays(in: model.displayedMonth).isEmpty)
  }

  @Test func focusingADayDoesNotChangeItsSelections() {
    let store = InMemoryDayMarksStore()
    let model = CalendarViewModel(store: store, now: now, timeZone: zone)
    let monday = model.selectedDay
    model.toggle(minuteOfDay: 540)
    model.select(day: monday.adding(days: 1))
    #expect(store.marks(on: model.selectedDay).isEmpty)
    #expect(store.marks(on: monday) == [540])
  }

  @Test func retryIsOfferedOnlyForAFailedRetryableStore() {
    let store = RetryableMarksStore()
    let model = CalendarViewModel(store: store, now: now, timeZone: zone)
    model.retrySync()
    #expect(store.retryCount == 0)
    store.syncStatus = .failed
    #expect(model.canRetrySync)
    model.retrySync()
    #expect(store.retryCount == 1)
    #expect(model.syncStatus == .loading)
    #expect(!model.canRetrySync)
    let memoryModel = CalendarViewModel(
      store: InMemoryDayMarksStore(), now: now, timeZone: zone)
    #expect(!memoryModel.canRetrySync)
  }
}

@MainActor
private final class RetryableMarksStore: DayMarksStore, MarksSyncRetrying {
  var syncStatus: MarksSyncStatus = .saved
  private(set) var retryCount = 0
  func marks(on day: CalendarDate) -> Set<Int> { [] }
  func setMarks(_ minutes: Set<Int>, on day: CalendarDate) {}
  func markedDays(in month: CalendarMonth) -> [CalendarDate: Int] { [:] }
  func retrySync() {
    retryCount += 1
    syncStatus = .loading
  }
}
