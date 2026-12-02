import Testing

@testable import Overlap

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// T-29 (QR-01, QR-02): a slot's text says what its look shows, so nothing depends on color
/// or dimming alone (design.md §2.3).
struct SessionCellStateTests {
  private func state(
    mode: SessionViewModel.Mode, selected: Bool = false, isFinal: Bool = false,
    started: Bool = false
  ) -> SessionCellState {
    SessionCellState(
      mode: mode, isSelected: selected, count: 3, participantCount: 5, isFinal: isFinal,
      hasStarted: started)
  }

  @Test func myTimesSaysAvailableOrNot() {
    #expect(state(mode: .mine, selected: true).status == "available")
    #expect(state(mode: .mine).status == "not available")
  }

  @Test func groupSaysTheCountAndTheFinalTime() {
    #expect(state(mode: .group).status == "3 of 5 free")
    #expect(state(mode: .group, isFinal: true).status == "3 of 5 free, final time")
  }

  @Test func startedGroupSlotsSayTheyStartedNotJustLookDimmed() {
    #expect(state(mode: .group, started: true).status == "3 of 5 free, already started")
    #expect(
      state(mode: .group, isFinal: true, started: true).status
        == "3 of 5 free, final time, already started")
  }

  @Test func myTimesDoesNotMentionStartedSlots() {
    // My Times cells stay tappable and undimmed, so they don't add the note.
    #expect(state(mode: .mine, started: true).status == "not available")
  }
}
