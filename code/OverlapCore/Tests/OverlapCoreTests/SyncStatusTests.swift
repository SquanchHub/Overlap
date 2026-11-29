// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
import Testing

@testable import OverlapCore

/// T-21: the My Times status line. The first matching rule wins. See design.md §5.2.
struct SyncStatusTests {
  @Test func noDocumentIsNotConfirmedEvenWithOtherFlags() {
    #expect(
      SyncStatus.derive(hasConfirmed: false, draft: [], confirmed: [], hasPendingWrites: false)
        == .notConfirmed)
    #expect(
      SyncStatus.derive(hasConfirmed: false, draft: [1], confirmed: [], hasPendingWrites: true)
        == .notConfirmed)
  }

  @Test func draftDifferentFromConfirmedIsUnconfirmedChanges() {
    #expect(
      SyncStatus.derive(hasConfirmed: true, draft: [1, 2], confirmed: [1], hasPendingWrites: false)
        == .unconfirmedChanges)
    // Takes priority over pending writes.
    #expect(
      SyncStatus.derive(hasConfirmed: true, draft: [], confirmed: [1], hasPendingWrites: true)
        == .unconfirmedChanges)
  }

  @Test func pendingWritesIsSavedLocally() {
    #expect(
      SyncStatus.derive(hasConfirmed: true, draft: [3], confirmed: [3], hasPendingWrites: true)
        == .savedLocally)
  }

  @Test func otherwiseSaved() {
    #expect(
      SyncStatus.derive(hasConfirmed: true, draft: [3], confirmed: [3], hasPendingWrites: false)
        == .saved)
    // An empty confirm ("not free at any of these times") is still saved.
    #expect(
      SyncStatus.derive(hasConfirmed: true, draft: [], confirmed: [], hasPendingWrites: false)
        == .saved)
  }
}
