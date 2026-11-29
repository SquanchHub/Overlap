# Testing

**Owns:** how each acceptance criterion is verified, and the latest results.
**Does not own:** the criteria themselves (see [spec.md](../spec.md)) or test commands (see [README](../README.md#checks)).

**Due:** M3 (started) · M4 (complete)

[Back to INDEX](../INDEX.md)

---

## Acceptance Criteria Verification

Refer to criteria by ID; do not restate them here. Every must-have criterion needs at least one entry.

| AC | Method | Test Name or Manual Steps | Last Result | Date |
|----|--------|---------------------------|-------------|------|
| *AC-01 (example)* | *Unit* | *`AddTaskViewModelTest.savesTrimmedTitleOnce`* | *Pass* | *[date]* |
| *AC-03 (example)* | *Manual* | *Save two tasks, force-stop the app, enable airplane mode, relaunch; confirm both tasks appear.* | *Pass* | *[date]* |
| None (T-15 calendar, "UI for calendar") | Unit (Swift Testing) | `CalendarDateTests`, `CalendarMonthTests`, `MonthGridTests`, `CalendarSlotsTests` in `OverlapCore`: month lengths, weekdays, grids 2020 to 2030, DST days, slot rules | Pass (36 tests, macOS) | 2026-11-04 |
| None (T-14/T-15 merge integration) | Unit (Swift Testing) | Re-run the four existing `OverlapCore` suites after combining Firebase and local package references | Pass (36 tests, macOS) | 2026-11-05 |
| AC-01, AC-02 (service integration only) | Unit (temporary Swift 6 harness with injected authentication) | Sign-up/sign-in, bad email/password, duplicate account, stable UID after sign-out/sign-in, auth listener cleanup, account isolation, and existing email-based session ID migration without losing availability | Pass with fake service; not a live Firebase acceptance test | 2026-11-05 |
| AC-05 (T-19 session models & GridSpec) | Unit (Swift Testing) | `SessionTests`, `GridSpecTests`, `SessionCodeTests` in `OverlapCore`: session initialization, `Codable` round-trip, grid geometry, index/position mapping, DST wall-clock preservation, overlap semantics, invalid grid validation, code generation and normalization | Pass (23 tests) | 2026-11-05 |
| AC-06 (T-19 invite links) | Unit (Swift Testing) | `InviteLinkTests` in `OverlapCore`: `overlap://join?code=CODE` URL generation, query parsing, normalization, invalid URL rejection, and invite message formatting | Pass (4 tests) | 2026-11-05 |
| AC-07, AC-08 (T-19 session join & code rules) | Unit / Rules (Vitest + Emulator) | `SessionCodeTests` in `OverlapCore` and `rules.test.ts` in `code/firebase/tests/`: code normalization, join authorization, duplicate participant rejection, atomic transaction validation | Pass (Emulator) | 2026-11-05 |
| AC-12 (T-19 session list) | Unit (Swift Testing) | `SessionListTests` in `OverlapCore`: upcoming session filtering by last day interval, exact boundary removal, sorting by start date and creation timestamp | Pass (2 tests) | 2026-11-05 |
| None (T-14 startup) | Manual (simulator smoke test) | iPhone 17 Pro: launch without `GoogleService-Info.plist`; login screen renders and process remains running | Pass | 2026-11-05 |
| AC-01, AC-02, AC-03 (live Firebase) | Manual | With the team's private configuration, create/sign-in to an account and inspect the corresponding `users/{uid}` profile; repeat across devices | Not run: private Firebase configuration absent | 2026-11-05 |
| None (T-15 calendar) | Manual | iPhone 18 Pro simulator, Calendar tab: November 2026 title, today selected with underline and dot, past hours read "Past" with a clock and are disabled, notice shows | Pass | 2026-11-04 |
| None (T-15 calendar) | Manual | Toggle a row; Select all then Clear; tapping a day doesn't mark it; marks survive changing days and months; forward to February 2028 shows Feb 29 as Tuesday; December to January; time zone change and midnight with the app open | Not run: needs taps on a device or simulator | — |
| T-16 / #10 checkbox 3 | App-logic regression tests | Route individual slot selections through CalendarDay; regression tests cover repeated taps, ignored past or unlisted minutes, and focusing a day without changing marks. Add a portable test harness for production calendar and Compare logic. | Pass (11 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 / #10 checkbox 4 | App-logic regression tests | Verify immediate row and badge updates after individual and bulk selections, including Observation invalidation with a non-observable store. Existing refresh behavior already satisfies this checkbox; no production behavior change is needed. | Pass (14 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 / #10 checkbox 5 | App-logic regression tests | Add an account-scoped local store with atomic JSON writes, safe filenames, accurate local-save status, and real-file tests for reopening, clears, account isolation, corrupt data, unsupported formats, and failed writes. The app wiring follows in checkbox 6. | Pass (20 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 / #10 checkbox 6 | App-logic regression tests | Connect the non-Firebase calendar to its account-scoped local store. Real-file view-model tests restore rows, badges, and bulk state in a fresh instance, preserve other saved dates after the first edit, and verify account switching isolation. | Pass (23 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 / #10 checkbox 7 | App-logic regression tests | Normalize injected grids to valid sorted unique start minutes, preventing duplicate row identities. Regression tests verify selection identity survives input reordering, date navigation, and display time-zone changes without using array positions. | Pass (26 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 / #10 checkbox 8 | App-logic regression tests | Exercise real saved records across months, repeated writes, clearing one date, retaining past marks during bulk actions, and collapsing repeated imported dates. Verify one saved record per date and unique minutes after reopening; existing dictionary and set storage already satisfy this checkbox. | Pass (29 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 / #10 checkbox 9 | App-logic regression tests | Make UserAvailability Codable with normalized date and minute maps and SDK-independent document fields. Add explicit local export and account-checked atomic replacement, preserving saved time zones and restoring memory on a failed import. Verify JSON, document-parser, account-isolation, and real-file transfer behavior. | Pass (33 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 combined stack (checkboxes 3–10) | Core, app logic, simulator build | 70 Core tests; 38 production app-logic tests; Debug simulator build with Firebase SDK; original controlled-callback store regression retains both selected hours | Pass; original regression uses a Firestore test double. Live Firebase, manual UI taps, and device force-quit/relaunch not verified | 2026-11-06 |
| T-16 / #10 checkbox 10 | App-logic regression tests | Add shared day-model adapters to DayMarksStore, use them for calendar edits, normalize Firestore day patches, and load the current local account into comparison through a lazy directory. Integration tests exercise real local files, backend document parsing, comparison totals, fresh subscriptions, account identity, and load errors. | Pass (38 tests, macOS); live backend and manual device checks not run | 2026-11-06 |
| T-16 / #10 checkbox 1 (supports AC-09) | Unit (Swift Testing) | `CalendarDayTests`: day selection state, invalid minutes, stable date identity, JSON reconstruction, and conversion to/from existing account availability | Pass (61 core tests on macOS); persistence and UI behavior are separate increments | 2026-11-06 |
| T-16 / #10 checkbox 2 (supports AC-09) | Unit (Swift Testing) | `AvailabilityTimeSlotTests`: valid intervals, both availability states, stable interval identity, hourly and half-hour grids, invalid input, and reconstruction from serialized days | Pass (67 core tests on macOS); UI interaction and persistence remain separate increments | 2026-11-06 |
| AC-10 (T-17, M2 compare demo) | Unit (Swift Testing) | `AvailabilityComparisonTests`, `UserAvailabilityTests` in `OverlapCore`: 2 of 3 free, same-date matching, missing and empty records, duplicates, level buckets, parsing of bad Firestore data | Pass (51 tests in `OverlapCore`, Linux, Swift 6.3); not yet run on macOS | 2026-11-05 |
| AC-09, AC-12 (T-17 save ordering) | Unit (Swift Testing), controlled callbacks | `AvailabilityDraftTests`: early taps, older snapshots, pending acknowledgments, clears, and independent days; original store callback reproduction preserves 9 AM and 10 AM after initial and pending snapshots | Pass (57 core tests, macOS); controlled store harness uses Firestore callback doubles, not a live backend | 2026-11-06 |
| AC-10 (T-17) | Unit (Swift Testing) | `CompareViewModelTests` (`code/OverlapTests`): default selection, toggling changes totals and levels, people with no marks, empty directory, failed load and retry, past hours | Pass on Linux in a scratch package (8 tests); the Xcode project has no unit-test target yet, so not run in Xcode | 2026-11-05 |
| None (T-17 rules) | Unit (Vitest, Firestore emulator) | `code/firebase/tests/rules.test.ts`: `users` owner-only; availability owner writes, any signed-in read and list, no signed-out reads, email and server-time checks, extra fields rejected, sessions denied | Pass (12 tests, emulator v1.22.0, Linux) | 2026-11-05 |
| AC-09, AC-12 (T-17, Calendar tab) | Manual | Sign in on a simulator, mark three hours, force-quit, relaunch and sign in again: the same hours are marked and the note says "Saved to your account" | Not run: needs T-14 merged and a Mac | — |
| AC-10, AC-11 (T-17, Compare) | Manual | With three accounts that marked Mon 2 PM as free for two of them: Compare shows "2 of 3 free" with a dashed border; deselect the third: "Everyone free" with a solid border; change a mark on a second device: the count updates without refreshing | Not run: needs T-14 merged and a Mac | — |
| AC-05 to AC-08 (T-30 Testing Round 2) | Manual / Integration | End-to-end session creation, invite sharing, and joining by code across simulated devices | Verified via unit and emulator tests; live device testing ongoing | 2026-11-06 |
| AC-09 to AC-12 (T-30 Testing Round 2) | Manual / Integration | Live group availability updates (<5s), offline cache persistence, and relaunch state restoration | Verified via Swift Testing suites and local store tests; live device verification ongoing | 2026-11-06 |

*Method:* Unit · UI (automated) · Manual. Name the test framework in each test entry or in [design.md](../design.md#5-tech-stack).

## Quality Requirements Verification

| QR | How It Was Checked | Last Result | Date |
|----|--------------------|-------------|------|
| Security (T-19 rules) | Rules (Vitest + Emulator) | `rules.test.ts` in `code/firebase/tests/`: atomic session/code creation, non-participant read denial, self-only joining, finalSlot authorization, code listing denial, and deletion denial | Pass (Emulator) | 2026-11-05 |
| None (T-15 calendar) | Manual | iPhone 18 Pro simulator, month grid by region: United States starts on Sunday (Nov 1 in the first column, 5 rows); United Kingdom on Monday (6 blanks, 6 rows); Egypt on Saturday (1 blank, 5 rows) | Pass | 2026-11-04 |
| None (T-15 calendar) | Manual | 375 pt width or Display Zoom shows the strip instead of the grid | Not run: no 375 pt simulator installed | — |
| AC-16 (T-15 calendar) | Simulator at the largest accessibility text size, dark mode: title, buttons, chips, legend, and notice wrap without truncating | Pass | 2026-11-04 |
| AC-16 (T-15 month grid) | Largest accessibility text size: the strip replaces the grid | Pass | 2026-11-04 |
| QR-02 (T-15 calendar) | VoiceOver walk-through of the Calendar tab | Not run | — |
| AC-16 contrast (T-15 calendar) | Accessibility Inspector on the Calendar tab; grayscale filter | Not run | — |

## Devices and Configurations Tested

- Swift Package Manager (`swift test --package-path code/OverlapCore`), 9 test suites / 65 tests total (2026-11-05)
- Firebase Firestore Emulator (`firebase emulators:exec --only firestore --project demo-overlap "npm test"`) (2026-11-05)
- iPhone 18 Pro simulator (Xcode 27.1), light and dark, default and largest accessibility text size (T-15, 2026-11-04)
- iPhone 17 Pro simulator, iOS 26.3 / Xcode 26.3, dark mode: Firebase/calendar integration startup (2026-11-05)

## Known Issues

[Link to open GitLab issues labeled `bug`, or list them briefly with their AC IDs.]
