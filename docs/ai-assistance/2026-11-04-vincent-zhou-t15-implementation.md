# T-15 Calendar Implementation

| Field | Detail |
|-------|--------|
| Date | 2026-11-04 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5) |
| Tasks | T-15 |
| Branches and MRs | All committed locally, not pushed, no MRs yet. Each branch is stacked on the one before: `feature/T-15-core` (MR A1) on `feature/T-15-calendar-interface`; `feature/T-15-core-link` (MR A2) on `feature/T-15-core`. |

## What the Assistant Did

- MR A1: implemented the `OverlapCore` calendar types from [the T-15 plan](../plans/t-15-calendar-interface.md) §4.3, writing the tests first.
  - Wrote the tests from the plan's §4.7 in `code/OverlapCore/Tests/OverlapCoreTests/`: `CalendarDateTests.swift`, `CalendarMonthTests.swift`, `MonthGridTests.swift`, and `CalendarSlotsTests.swift`.
  - Added `Models/CalendarDate.swift`, `Models/CalendarMonth.swift`, `Logic/MonthGrid.swift`, `Logic/CalendarSlots.swift`, and `Logic/DayMarksStore.swift` under `code/OverlapCore/Sources/OverlapCore/`. Day arithmetic uses Howard Hinnant's published civil-day algorithms. Instants use a Gregorian Foundation `Calendar`.
  - In `design.md`, added a "Calendar types (T-15)" subsection to §5.2 and a note to §5.4 on why `DayMarksStore` is in Core, why it is synchronous, and why the view-built store is temporary.

- MR A2: linked `OverlapCore` to the app target by editing `code/Overlap.xcodeproj/project.pbxproj` by hand rather than through Xcode. Added a local package reference, a product dependency, and a Frameworks build file, using new `B0…` object IDs so they cannot collide with the `A0…` IDs on Zachary Fitzpatrick's `FirebaseAuth` branch.

No app target source code was changed on these branches.

## What the Student Did

- Asked the assistant to implement against the T-15 design plan.
- Chose to record AI assistance in this log rather than in comments in the code.

## Verification

- `swift test` in `code/OverlapCore` on macOS, with Xcode 27.1 and Swift 6.4: 36 tests in 4 suites passed. Before the implementation, the tests did not build, because the target had no sources.
- `swift format lint` reported nothing on the nine new Swift files.
- MR A2: `plutil -lint` passed on the project file, and `objectVersion` is still 71. In a scratch copy, a temporary app file that imported `OverlapCore` and used `CalendarMonth` built for the iOS Simulator in Debug and in Release. The temporary file was not committed.
- Not verified: `swift test` on Windows; opening the project in the Xcode GUI, which may rewrite the hand-written entries; and merging with the `FirebaseAuth` branch, which also edits `packageReferences` and `packageProductDependencies`.

## Follow-Ups

- Team decisions D1 to D8 in the plan are still unanswered. Defaults are in use, including D3, Kush Arora's ownership of `CalendarDay` and the store behind `DayMarksStore`.
