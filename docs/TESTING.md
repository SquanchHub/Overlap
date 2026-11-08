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
