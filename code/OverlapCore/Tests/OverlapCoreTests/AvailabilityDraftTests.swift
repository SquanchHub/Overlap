import Testing

@testable import OverlapCore

// AI assistance: OpenAI Codex; see docs/ai-assistance/2026-11-06-kush-arora-t17-save-order.md.
struct AvailabilityDraftTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 9)!
  private let tuesday = CalendarDate(year: 2026, month: 11, day: 10)!

  @Test func initialSnapshotCannotEraseAnEarlyTap() {
    var draft = AvailabilityDraft()
    draft.setMarks([540], on: monday)
    draft.applySnapshot([:], hasPendingWrites: false)
    #expect(draft.days[monday] == [540])
    #expect(draft.hasUnacknowledgedEdits)
    draft.applySnapshot([monday: [540]], hasPendingWrites: true)
    draft.setMarks((draft.days[monday] ?? []).union([600]), on: monday)
    #expect(draft.days[monday] == [540, 600])
  }

  @Test func olderSnapshotsCannotUndoRapidEdits() {
    var draft = AvailabilityDraft()
    draft.applySnapshot([monday: [540]], hasPendingWrites: false)
    draft.setMarks([540, 600], on: monday)
    draft.setMarks([600], on: monday)
    draft.applySnapshot([monday: [540, 600]], hasPendingWrites: true)
    #expect(draft.days[monday] == [600])
    draft.applySnapshot([monday: [540, 600]], hasPendingWrites: false)
    #expect(draft.days[monday] == [600])
    #expect(draft.hasUnacknowledgedEdits)
  }

  @Test func matchingPendingSnapshotDoesNotAcknowledgeAnEdit() {
    var draft = AvailabilityDraft()
    draft.setMarks([600], on: monday)
    draft.applySnapshot([monday: [600]], hasPendingWrites: true)
    #expect(draft.hasUnacknowledgedEdits)
    draft.applySnapshot([:], hasPendingWrites: false)
    #expect(draft.days[monday] == [600])
  }

  @Test func acknowledgedEditsAllowLaterRemoteChanges() {
    var draft = AvailabilityDraft()
    draft.setMarks([600], on: monday)
    draft.applySnapshot([monday: [600]], hasPendingWrites: false)
    #expect(!draft.hasUnacknowledgedEdits)
    draft.applySnapshot([monday: [720]], hasPendingWrites: false)
    #expect(draft.days[monday] == [720])
  }

  @Test func clearedDayStaysClearedUntilAcknowledged() {
    var draft = AvailabilityDraft()
    draft.applySnapshot([monday: [540]], hasPendingWrites: false)
    draft.setMarks([], on: monday)
    draft.applySnapshot([monday: [540]], hasPendingWrites: false)
    #expect(draft.days[monday] == nil)
    #expect(draft.hasUnacknowledgedEdits)
    draft.applySnapshot([:], hasPendingWrites: false)
    #expect(!draft.hasUnacknowledgedEdits)
  }

  @Test func snapshotsStillUpdateUntouchedDaysAndAcknowledgeIndependently() {
    var draft = AvailabilityDraft()
    draft.setMarks([540], on: monday)
    draft.setMarks([600], on: tuesday)
    draft.applySnapshot([monday: [540], tuesday: [720]], hasPendingWrites: false)
    #expect(draft.days[monday] == [540])
    #expect(draft.days[tuesday] == [600])
    #expect(draft.hasUnacknowledgedEdits)
    draft.applySnapshot([monday: [780], tuesday: [600]], hasPendingWrites: false)
    #expect(draft.days[monday] == [780])
    #expect(draft.days[tuesday] == [600])
    #expect(!draft.hasUnacknowledgedEdits)
  }
}
