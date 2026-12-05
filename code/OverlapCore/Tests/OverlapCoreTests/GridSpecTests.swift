// AI assistance: docs/ai-assistance/2026-11-18-zachary-fitzpatrick-t19-session-models-tests.md.

import Foundation
import Testing
@testable import OverlapCore

/// Tests for GridSpec geometry, indexing, time zones, DST wall-clock preservation, and validation (T-19).
@Test func defaultGridSpec() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    #expect(grid.slotsPerDay == 28)
    #expect(grid.slotCount == 196)
    #expect(grid.isValid)
}

@Test func indexPositionRoundTrip() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    // Verify slot index to position mapping and round-trip consistency across all grid cells
    for day in 0..<grid.dayCount {
        for slotOfDay in 0..<grid.slotsPerDay {
            let index = grid.slotIndex(day: day, slotOfDay: slotOfDay)
            let (d, s) = grid.position(of: index)
            #expect(d == day)
            #expect(s == slotOfDay)
        }
    }
}

@Test func intervalInNonUTCTimeZone() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let slotInterval = grid.interval(of: 0)

    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "America/Chicago")!

    let components = cal.dateComponents([.hour, .minute], from: slotInterval.start)
    #expect(components.hour == 8)
    #expect(components.minute == 0)
    #expect(slotInterval.duration == 1800)
}

@Test func dstTransitionWallClockPreservation() {
    let gridSpring = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-03-07")

    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "America/Chicago")!

    // Verify wall-clock time is preserved across Daylight Saving Time transitions
    for day in 0..<7 {
        let slotIndex = gridSpring.slotIndex(day: day, slotOfDay: 0)
        let slotInterval = gridSpring.interval(of: slotIndex)
        let components = cal.dateComponents([.hour, .minute], from: slotInterval.start)
        #expect(components.hour == 8)
        #expect(components.minute == 0)
    }
}

@Test func partialOverlap() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let slot0 = grid.interval(of: 0)

    let testInterval = DateInterval(start: slot0.start.addingTimeInterval(300), end: slot0.start.addingTimeInterval(900))
    let overlapping = grid.slots(overlapping: testInterval)
    #expect(overlapping == [0])
}

@Test func edgeIntervalNoOverlap() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let slot0 = grid.interval(of: 0)
    let slot1 = grid.interval(of: 1)

    let endingAtSlot1Start = DateInterval(start: slot0.start, end: slot1.start)
    let overlappingEnding = grid.slots(overlapping: endingAtSlot1Start)
    #expect(!overlappingEnding.contains(1))
    #expect(overlappingEnding == [0])

    let startingAtSlot0End = DateInterval(start: slot0.end, end: slot1.end)
    let overlappingStarting = grid.slots(overlapping: startingAtSlot0End)
    #expect(!overlappingStarting.contains(0))
    #expect(overlappingStarting == [1])
}

@Test func intervalsOutsideGridReturnNoSlots() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let full = grid.fullInterval()

    let beforeGrid = DateInterval(start: full.start.addingTimeInterval(-3600), end: full.start)
    let afterGrid = DateInterval(start: full.end, end: full.end.addingTimeInterval(3600))

    #expect(grid.slots(overlapping: beforeGrid).isEmpty)
    #expect(grid.slots(overlapping: afterGrid).isEmpty)
}

@Test func gridValidation() {
    let valid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    #expect(valid.isValid)

    // Test validation checks for invalid day counts, slot minutes, and bounds
    let invalidDayCount = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01", dayCount: 15)
    #expect(!invalidDayCount.isValid)

    let invalidSlotMinutes = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01", slotMinutes: 45)
    #expect(!invalidSlotMinutes.isValid)

    let invalidStart = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01", dayStartMinute: 100)
    #expect(!invalidStart.isValid)

    let invalidEnd = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01", dayEndMinute: 1500)
    #expect(!invalidEnd.isValid)

    let invalidDivisibility = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01", dayStartMinute: 480, dayEndMinute: 1300, slotMinutes: 30)
    #expect(!invalidDivisibility.isValid)

    let invalidDateStr = GridSpec(timeZoneID: "America/Chicago", startDate: "invalid-date")
    #expect(!invalidDateStr.isValid)

    let invalidTZ = GridSpec(timeZoneID: "Invalid/TimeZone", startDate: "2026-11-01")
    #expect(!invalidTZ.isValid)
}

@Test func fullIntervalAndLastDayInterval() {
    let grid = GridSpec(timeZoneID: "America/Chicago", startDate: "2026-11-01")
    let full = grid.fullInterval()
    let firstSlot = grid.interval(of: 0)
    let lastSlot = grid.interval(of: grid.slotCount - 1)

    #expect(full.start == firstSlot.start)
    #expect(full.end == lastSlot.end)

    let lastDay = grid.lastDayInterval()
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "America/Chicago")!

    let startComponents = cal.dateComponents([.year, .month, .day, .hour, .minute], from: lastDay.start)
    #expect(startComponents.day == 7)
    #expect(startComponents.hour == 0)
    #expect(startComponents.minute == 0)

    #expect(lastDay.duration >= 82800 && lastDay.duration <= 90000)
}
