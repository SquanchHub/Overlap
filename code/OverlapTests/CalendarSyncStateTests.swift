import OverlapCore
import Testing

@testable import Overlap

// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-firebase-integration-review.md.
struct CalendarSyncStateTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 16)!
  private let tuesday = CalendarDate(year: 2026, month: 11, day: 17)!

  @Test func aSuccessfulDifferentDayCannotHideARejectedWrite() {
    var state = CalendarSyncState()
    state.receive([:], hasPendingWrites: false, isFromCache: false)
    let first = state.beginWrite([540], on: monday)
    let second = state.beginWrite([600], on: tuesday)
    state.writeFinished(on: monday, revision: first, failed: true)
    state.writeFinished(on: tuesday, revision: second, failed: false)
    #expect(state.status == .failed)
    #expect(state.days[monday] == [540])
    #expect(state.pendingEdits[monday] == [540])
  }

  @Test func anOlderFailureCannotUndoANewerSuccessfulSave() {
    var state = CalendarSyncState()
    state.receive([:], hasPendingWrites: false, isFromCache: false)
    let older = state.beginWrite([540], on: monday)
    let newer = state.beginWrite([540, 600], on: monday)
    state.writeFinished(on: monday, revision: newer, failed: false)
    state.receive([monday: [540, 600]], hasPendingWrites: false, isFromCache: false)
    state.writeFinished(on: monday, revision: older, failed: true)
    #expect(state.status == .saved)
    #expect(state.days[monday] == [540, 600])
  }

  @Test func anOlderSuccessCannotHideANewerRejectedEdit() {
    var state = CalendarSyncState()
    state.receive([:], hasPendingWrites: false, isFromCache: false)
    let older = state.beginWrite([540], on: monday)
    let newer = state.beginWrite([600], on: monday)
    state.writeFinished(on: monday, revision: newer, failed: true)
    state.writeFinished(on: monday, revision: older, failed: false)
    #expect(state.status == .failed)
    #expect(state.days[monday] == [600])
  }

  @Test func matchingCachedDataCannotAcknowledgeAnUnsavedEdit() {
    var state = CalendarSyncState()
    _ = state.beginWrite([540], on: monday)
    state.receive([monday: [540]], hasPendingWrites: false, isFromCache: true)
    #expect(state.status == .savedOnDevice)
    state.receive([monday: [600]], hasPendingWrites: false, isFromCache: false)
    #expect(state.days[monday] == [540])
    #expect(state.status == .savedOnDevice)
    state.receive([monday: [540]], hasPendingWrites: false, isFromCache: false)
    #expect(state.pendingEdits.isEmpty)
    #expect(state.status == .saved)
  }

  @Test func aWriteCompletionAloneDoesNotAcknowledgeAllPendingEdits() {
    var state = CalendarSyncState()
    state.receive([:], hasPendingWrites: false, isFromCache: false)
    let revision = state.beginWrite([540], on: monday)
    state.writeFinished(on: monday, revision: revision, failed: false)
    #expect(state.status == .savedOnDevice)
    state.receive([monday: [540]], hasPendingWrites: true, isFromCache: false)
    #expect(state.status == .savedOnDevice)
  }

  @Test func retryKeepsAnExplicitClearAndAcceptsOtherRemoteDates() {
    var state = CalendarSyncState()
    state.receive([monday: [540]], hasPendingWrites: false, isFromCache: false)
    let revision = state.beginWrite([], on: monday)
    state.writeFinished(on: monday, revision: revision, failed: true)
    state.listenerDidFail()
    state.prepareForRetry()
    #expect(state.status == .loading)
    #expect(state.pendingEdits[monday] == [])
    state.receive(
      [monday: [540], tuesday: [840]], hasPendingWrites: false, isFromCache: false)
    #expect(state.days[monday] == nil)
    #expect(state.days[tuesday] == [840])
    #expect(state.pendingEdits.count == 1)
    state.receive([tuesday: [840]], hasPendingWrites: false, isFromCache: false)
    #expect(state.pendingEdits.isEmpty)
    #expect(state.status == .saved)
  }

  @Test func replayingPendingEditsInvalidatesOldWriteCompletions() {
    var state = CalendarSyncState()
    let previous = state.beginWrite([540], on: monday)
    state.listenerDidFail()
    state.prepareForRetry()
    let replay = state.beginWrite(state.pendingEdits[monday]!, on: monday)
    state.writeFinished(on: monday, revision: previous, failed: true)
    state.receive([monday: [540]], hasPendingWrites: false, isFromCache: false)
    state.writeFinished(on: monday, revision: replay, failed: false)
    #expect(state.status == .saved)
  }
}
