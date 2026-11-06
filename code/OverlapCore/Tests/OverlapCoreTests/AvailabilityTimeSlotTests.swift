import Foundation
import Testing

@testable import OverlapCore

// AI assistance: see docs/ai-assistance/2026-11-06-kush-arora-t16-slot-availability.md.
struct AvailabilityTimeSlotTests {
  private let monday = CalendarDate(year: 2026, month: 11, day: 9)!

  @Test func intervalValidationIncludesTheEndOfDay() throws {
    let slot = try #require(
      AvailabilityTimeSlot(startMinute: 1410, endMinute: 1440, isAvailable: true))
    #expect(slot.startMinute == 1410)
    #expect(slot.endMinute == 1440)
    #expect(slot.isAvailable)
    for (start, end) in [
      (-1, 30), (540, 540), (600, 540), (1410, 1441), (1440, 1440),
      (Int.min, Int.max),
    ] {
      #expect(AvailabilityTimeSlot(startMinute: start, endMinute: end, isAvailable: false) == nil)
    }
  }

  @Test func hourlyGridIncludesBothAvailabilityStates() {
    let day = CalendarDay(date: monday, availableMinutes: [540, 1200])
    let slots = day.timeSlots(startMinutes: CalendarSlots.hourlyNineToNine)
    #expect(slots.count == 12)
    #expect(slots.first?.startMinute == 540)
    #expect(slots.first?.endMinute == 600)
    #expect(slots.last?.endMinute == 1260)
    #expect(slots.filter(\.isAvailable).map(\.startMinute) == [540, 1200])
    #expect(slots.filter { !$0.isAvailable }.count == 10)
  }

  @Test func identitiesSurviveReorderingAndSelectionChanges() {
    var day = CalendarDay(date: monday, availableMinutes: [540])
    let before = day.timeSlots(startMinutes: [600, 540, 540])
    day.setAvailable(false, at: 540)
    let after = day.timeSlots(startMinutes: [540, 600])
    #expect(before.map(\.startMinute) == [540, 600])
    #expect(before.map(\.id) == after.map(\.id))
    #expect(before.first?.isAvailable == true)
    #expect(after.first?.isAvailable == false)
    #expect(before.first?.id == 540..<600)
    #expect(day.id == monday)
  }

  @Test func halfHourGridKeepsItsWallClockIntervals() {
    let day = CalendarDay(date: monday, availableMinutes: [840, 1410])
    let slots = day.timeSlots(startMinutes: [840, 870, 1410], durationMinutes: 30)
    #expect(slots.map(\.endMinute) == [870, 900, 1440])
    #expect(slots.map(\.isAvailable) == [true, false, true])
    let entireDay = day.timeSlots(startMinutes: [0], durationMinutes: 1440)
    #expect(entireDay.first?.id == 0..<1440)
  }

  @Test func malformedGridDoesNotOverflowOrModifySavedMarks() {
    let day = CalendarDay(date: monday, availableMinutes: [540, 1410])
    let slots = day.timeSlots(startMinutes: [Int.min, -1, 540, 1410, 1440, Int.max])
    #expect(slots.map(\.startMinute) == [540])
    for duration in [Int.min, -30, 0, 1441, Int.max] {
      #expect(day.timeSlots(startMinutes: [540], durationMinutes: duration).isEmpty)
    }
    #expect(day.timeSlots(startMinutes: []).isEmpty)
    #expect(day.availableMinutes == [540, 1410])
  }

  @Test func savedDayReconstructsTheSameSlotStates() throws {
    let day = CalendarDay(date: monday, availableMinutes: [540, 600])
    let data = try JSONEncoder().encode(day)
    let restored = try JSONDecoder().decode(CalendarDay.self, from: data)
    let grid = [540, 600, 660]
    #expect(restored.timeSlots(startMinutes: grid) == day.timeSlots(startMinutes: grid))
    let record = UserAvailability(
      userId: "user1", email: "person@wisc.edu", timeZoneID: "America/Chicago",
      days: [monday: restored.availableMinutes])
    #expect(
      record.calendarDay(on: monday).timeSlots(startMinutes: grid).map(\.isAvailable)
        == [true, true, false])
  }
}
