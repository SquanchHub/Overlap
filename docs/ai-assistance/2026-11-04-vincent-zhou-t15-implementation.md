# T-15 Calendar Implementation

| Field | Detail |
|-------|--------|
| Date | 2026-11-04 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5) |
| Tasks | T-15 |
| Branches and MRs | Pushed on 2026-11-04 at Vincent's request. Each branch has its own MR, targeting the branch below it. Each branch is stacked on the one before: `feature/T-15-core` (MR A1) on `feature/T-15-calendar-interface`; `feature/T-15-core-link` (MR A2) on `feature/T-15-core`; `feature/T-15-calendar-screen` (MR B) on `feature/T-15-core-link`; `feature/T-15-month-grid` (MR C) on `feature/T-15-calendar-screen`. |

## What the Assistant Did

- MR A1: implemented the `OverlapCore` calendar types from [the T-15 plan](../plans/t-15-calendar-interface.md) §4.3, writing the tests first.
  - Wrote the tests from the plan's §4.7 in `code/OverlapCore/Tests/OverlapCoreTests/`: `CalendarDateTests.swift`, `CalendarMonthTests.swift`, `MonthGridTests.swift`, and `CalendarSlotsTests.swift`.
  - Added `Models/CalendarDate.swift`, `Models/CalendarMonth.swift`, `Logic/MonthGrid.swift`, `Logic/CalendarSlots.swift`, and `Logic/DayMarksStore.swift` under `code/OverlapCore/Sources/OverlapCore/`. Day arithmetic uses Howard Hinnant's published civil-day algorithms. Instants use a Gregorian Foundation `Calendar`.
  - In `design.md`, added a "Calendar types (T-15)" subsection to §5.2 and a note to §5.4 on why `DayMarksStore` is in Core, why it is synchronous, and why the view-built store is temporary.

- MR A2: linked `OverlapCore` to the app target by editing `code/Overlap.xcodeproj/project.pbxproj` by hand rather than through Xcode. Added a local package reference, a product dependency, and a Frameworks build file, using new `B0…` object IDs so they cannot collide with the `A0…` IDs on Zachary Fitzpatrick's `FirebaseAuth` branch.
- MR B: built the Calendar tab.
  - Added `CalendarViewModel`, `InMemoryDayMarksStore`, and the views in `code/Overlap/Views/Calendar/`: `CalendarView`, `CalendarDayStrip`, `CalendarDayCell`, `DaySlotsView`, `CalendarDayBadge`, `SlotState`, and `SlotRow`.
  - Also added `CalendarDate+Format.swift`, which the plan does not list. It holds the shared Gregorian date formatting.
  - Added `Resources/Localizable.xcstrings` with `calendar.*` keys only, and the tab line in `OverlapApp.swift`.
  - In `design.md`, added the Calendar row to §2, a new §2.5, the `CalendarViewModel` row in §3, and the new files to §5.1, all marked (proposed).
  - Recorded results in `docs/TESTING.md`.
- MR C: added `CalendarMonthView`. `CalendarView` now shows the grid when it fits and the strip otherwise, and always the strip at accessibility text sizes. The first weekday comes from the environment calendar. Updated §2.5 and §5.1 of `design.md`, and `docs/TESTING.md`.
- Lint fixes: `swift format lint` exits 0 even when it warns, so the first runs were wrongly read as clean. The warnings, mostly long lines, were fixed in separate commits on A1 and on B. The local, unpushed branches were then rebased onto those fixes.
- Two departures from the plan:
  - Day cells use the `.isSelected` trait, and their label leaves out the word "selected" so VoiceOver doesn't say it twice.
  - Previous and Next are disabled at January 1900 and December 2100.

## What the Student Did

- Asked the assistant to implement against the T-15 design plan.
- Chose to record AI assistance in this log rather than in comments in the code.

## Verification

- `swift test` in `code/OverlapCore` on macOS, with Xcode 27.1 and Swift 6.4: 36 tests in 4 suites passed. Before the implementation, the tests did not build, because the target had no sources.
- `swift format lint` reports no warnings on any T-15 Swift file, checked by reading its output, not its exit code.
- MR A2: `plutil -lint` passed on the project file, and `objectVersion` is still 71. In a scratch copy, a temporary app file that imported `OverlapCore` and used `CalendarMonth` built for the iOS Simulator in Debug and in Release. The temporary file was not committed.
- MR B: the app built for the iOS Simulator in Debug and Release. The string catalog was unchanged after building.
- MR B, on the iPhone 18 Pro simulator, using a scratch copy that opened to the Calendar tab with one future hour marked:
  - In light mode, and in dark mode at the largest accessibility text size, the screen showed the right month, today's underline and dot, disabled past rows, and the notice, with nothing truncated.
  - The assistant could not tap the simulator. So toggling, bulk actions, month navigation, February 2028, and clock changes were not exercised.
  - VoiceOver and Accessibility Inspector contrast checks were not run.
- MR C, same simulator: the grid's first weekday and shape were right for the United States, United Kingdom, and Egypt regions, set with `-AppleLocale`. The largest accessibility text size showed the strip. A 375 pt width was not checked, because no such simulator is installed.
- Not verified: `swift test` on Windows; opening the project in the Xcode GUI, which may rewrite the hand-written entries; and merging with the `FirebaseAuth` branch, which also edits `packageReferences` and `packageProductDependencies`.

## Follow-Ups

- Team decisions D1 to D8 in the plan are still unanswered. Defaults are in use, including D3, Kush Arora's ownership of `CalendarDay` and the store behind `DayMarksStore`.
