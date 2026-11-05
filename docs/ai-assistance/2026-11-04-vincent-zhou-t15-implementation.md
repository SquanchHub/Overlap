# T-15 Calendar Implementation

| Field | Detail |
|-------|--------|
| Date | 2026-11-04 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5) |
| Tasks | T-15 |
| Branches and MRs | `feature/T-15-core` (MR A1): committed locally, not pushed, no MR yet. Stacked on `feature/T-15-calendar-interface`. |

## What the Assistant Did

- MR A1: implemented the `OverlapCore` calendar types from [the T-15 plan](../plans/t-15-calendar-interface.md) §4.3, writing the tests first.
  - Wrote the tests from the plan's §4.7 in `code/OverlapCore/Tests/OverlapCoreTests/`: `CalendarDateTests.swift`, `CalendarMonthTests.swift`, `MonthGridTests.swift`, and `CalendarSlotsTests.swift`.
  - Added `Models/CalendarDate.swift`, `Models/CalendarMonth.swift`, `Logic/MonthGrid.swift`, `Logic/CalendarSlots.swift`, and `Logic/DayMarksStore.swift` under `code/OverlapCore/Sources/OverlapCore/`. Day arithmetic uses Howard Hinnant's published civil-day algorithms. Instants use a Gregorian Foundation `Calendar`.
  - In `design.md`, added a "Calendar types (T-15)" subsection to §5.2 and a note to §5.4 on why `DayMarksStore` is in Core, why it is synchronous, and why the view-built store is temporary.

No app target code or Xcode project file was changed on this branch.

## What the Student Did

- Asked the assistant to implement against the T-15 design plan.
- Chose to record AI assistance in this log rather than in comments in the code.

## Verification

- `swift test` in `code/OverlapCore` on macOS, with Xcode 27.1 and Swift 6.4: 36 tests in 4 suites passed. Before the implementation, the tests did not build, because the target had no sources.
- `swift format lint` reported nothing on the nine new Swift files.
- Not verified: `swift test` on Windows, and use of these types from the app, which needs the package link in MR A2.

## Follow-Ups

- Team decisions D1 to D8 in the plan are still unanswered. Defaults are in use, including D3, Kush Arora's ownership of `CalendarDay` and the store behind `DayMarksStore`.
