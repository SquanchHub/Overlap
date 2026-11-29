import EventKit
import Testing

@testable import Overlap

// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.

/// T-25a: which calendar events count as busy (design.md §4.4, AC-17).
struct EventKitCalendarServiceTests {
  private func busy(
    allDay: Bool = false, availability: EKEventAvailability = .busy,
    status: EKEventStatus = .confirmed, me: EKParticipantStatus? = nil
  ) -> Bool {
    EventKitCalendarService.isBusy(
      isAllDay: allDay, availability: availability, status: status, currentUserStatus: me)
  }

  @Test func aNormalEventIsBusy() {
    #expect(busy())
    #expect(busy(status: .none))
    #expect(busy(status: .tentative))
  }

  @Test func tentativeUnavailableAndUnsupportedAvailabilityCountAsBusy() {
    #expect(busy(availability: .tentative))
    #expect(busy(availability: .unavailable))
    #expect(busy(availability: .notSupported))
  }

  @Test func allDayFreeAndCanceledEventsAreNotBusy() {
    #expect(!busy(allDay: true))
    #expect(!busy(availability: .free))
    #expect(!busy(status: .canceled))
  }

  @Test func onlyADeclinedInvitationIsSkipped() {
    #expect(!busy(me: .declined))
    #expect(busy(me: .accepted))
    #expect(busy(me: .pending))
    #expect(busy(me: .tentative))
    #expect(busy(me: nil))
  }
}
