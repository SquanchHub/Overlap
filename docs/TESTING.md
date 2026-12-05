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
| AC-16 (T-29, every screen) | XCUITest audit / Unit | `AccessibilityAuditUITests` visits Login, Guide, Home, Account, Start, Join, Session (My Times and Group), Friends, Sessions, Calendar, and Compare at the default size, the largest accessibility size, and in dark mode, and runs Xcode's accessibility audit (contrast, clipped text, Dynamic Type, labels, traits) on each. `ColorContrastTests` checks the app's named colors at 4.5:1 or better in light, dark, and both high-contrast modes. | Pass: 3 audit tests, 0 failures, on the iPhone 18 Pro simulator (full run). The audit's ignore rules are listed in design.md §2.3. | 2026-11-29 |
| AC-17, AC-14 (T-25a calendar import, fake calendar) | Unit / ViewModel / XCUITest | `BusySlotsTests` (11) in `OverlapCore`; `EventKitCalendarServiceTests` (busy-event rule) and `SessionImportTests` (8: empty draft applied directly, replace asked before overwriting, cancel keeps the draft, denied access shows the note with no error, read failure message, `.calendar` source after edits) in `OverlapTests`; UI tests `testImportFromCalendarAsksBeforeReplacingThenFillsTheGrid` and `testDeniedCalendarAccessShowsANoteAndKeepsHandMarking`; rules suite "Calendar import uploads only free slots" | Pass: Core 130; app unit 136 on iPhone 18 Pro simulator; both new UI tests pass (the import test first failed on nested alert buttons, which was fixed, then twice on the sign-up focus and guide Skip flake before passing). Rules emulator: 64 passed (56 existing + 8 new), Node 24.22.3, firebase-tools 15.37.0. Not yet checked on a device with real EventKit events, so AC-17 and AC-14 stay open. | 2026-11-29 |
| AC-01, AC-02, AC-05 to AC-12 (live app flow) | XCUITest with production Firebase | Signup host/guest, Start/code/share-sheet Copy, normalized Join, both confirmations and group counts, guest relaunch, wrong-password rejection and host sign-in, Home/Sessions, Calendar save and relaunch, sign-out | Pass: live UI case, zero failures. Administrator reads verified two real accounts, both confirmed slot 0 and the Calendar mark on the server before cleanup. | 2026-11-19 |
| M3 native Firebase and offline queues | Swift SDK integration | Calendar day merge/clear, disabled-network Calendar/session writes, reconnect acknowledgements and combined counts, plus existing auth/session privacy/list/join checks | Pass: expanded native integration case. Offline simulated with Firestore.disableNetwork(), not physical airplane mode. | 2026-11-19 |
| M3 full default regression | Native / portable / emulator | Shared Overlap scheme with both test targets; portable app/Core; current rules | Pass: 112 native unit + 6 UI; 2 opt-in live tests skipped. Portable app 112; Core 112; rules emulator 56. | 2026-11-19 |
| AC-05 to AC-08 (T-20 verification) | Native SDK / ViewModels | Delayed create/join responses check repeated taps and account switches; opt-in native Firebase test covers two accounts, creation, normalized/idempotent join, privacy, lists and shared availability | 99 portable tests pass; live native check passes, temporary accounts/records removed. Normal native regression passes 99 tests, with the live test skipped by default. | 2026-11-18 |
| T-24 / #18 integrated UI coverage | XCUITest / native regression | Signup, Start/code/Home, invalid/valid Join, pending invite through signup, toggle on/off, confirm and Group counts, reopen saved marks, confirm an empty response | All six UI cases verified: five passed in the integrated run; the extended grid case passed its corrected targeted rerun. Native: 112 passed, one opt-in live test skipped. Portable app: 112 passed; Core: 112 passed. Final changes await MR review/merge. | 2026-11-19 |
| T-24 / #18 checkbox 4 | Existing tests / build | Native app tests, portable app logic and Core; exclude Info.plist from copied resources | Pass: 95 native app tests, 95 portable app tests and 112 Core tests; Info.plist copied-resource warning absent. Existing formatting warnings remain in unchanged Swift files. | 2026-11-18 |
| T-24 / #18 checkbox 3 | Native shared scheme | Canonical `xcodebuild test` with both targets; Debug active architecture aligns package and app builds | Pass: 95 native unit tests and one UI launch smoke test; complete result bundle reports zero failures on iPhone 17 / iOS 26.3. | 2026-11-18 |
| T-24 / #18 checkbox 2 | Native UI build | OverlapUITests launch smoke test explicitly passes `-useFakeServices` | Native UI target builds; launch smoke test passes on iPhone 17 / iOS 26.3 with zero failures. | 2026-11-18 |
| T-24 / #18 checkbox 1 | Native build | Hosted OverlapTests target compiles the production app and all current test sources; temporary ignored verification scheme | Native build-for-testing and all 95 native tests pass on iPhone 17 / iOS 26.3; shared scheme remains its next increment. | 2026-11-18 |
| AC-06 to AC-08 (T-20 routing state) | Unit / build | `InviteRoutingStateTests`: pending invite consumed once after sign-in, signed-in routing, invalid links, latest pending invite and sign-out reset; service-backed destination compiles | 75 app-logic tests and simulator build pass; native navigation checks and the shared grid remain pending. | 2026-11-18 |
| AC-07, AC-08 (T-20 Join screen) | Unit / build | `JoinSessionViewModelTests`: no automatic prefill submission, normalization, malformed/unknown codes, idempotent success, offline retry, capacity and account checks | 70 app-logic tests and simulator build pass; native UI flows and session navigation follow. | 2026-11-18 |
| AC-05, AC-06 (T-20 Start screen) | Unit / build | `StartSessionViewModelTests`: trimmed name limits, standard grid, preserved result on repeat submission, offline retry, account-change rejection; shared invite uses `InviteLink.message` | 64 app-logic tests pass (four new). UI and live SDK creation checks pending; route button follows in checklist item 5. | 2026-11-18 |
| AC-05 to AC-08 (T-20 Firestore adapter) | Build / regression | Compile atomic create/join, account-scoped listeners, live services injection, and Network path monitor against Firebase SDK 11.15.0; rerun portable app logic | Simulator build passes; 60 portable tests and 40 emulator rules tests pass. Live SDK operations and UI acceptance checks remain pending. | 2026-11-18 |
| AC-05 to AC-08 (T-20 service contracts only) | Unit (Swift Testing) | `FakeSessionServiceTests`: shared-client streams, idempotent membership, private reads, sign-out cleanup, code collisions, capacity, host finalization, validation, and connectivity | Pass: 9 new tests; 60 app-logic tests total. No live session adapter or UI acceptance test in this increment. | 2026-11-18 |
| *AC-01 (example)* | *Unit* | *`AddTaskViewModelTest.savesTrimmedTitleOnce`* | *Pass* | *[date]* |
| *AC-03 (example)* | *Manual* | *Save two tasks, force-stop the app, enable airplane mode, relaunch; confirm both tasks appear.* | *Pass* | *[date]* |
| None (T-15 calendar, "UI for calendar") | Unit (Swift Testing) | `CalendarDateTests`, `CalendarMonthTests`, `MonthGridTests`, `CalendarSlotsTests` in `OverlapCore`: month lengths, weekdays, grids 2020 to 2030, DST days, slot rules | Pass (36 tests, macOS) | 2026-11-04 |
| None (T-14/T-15 merge integration) | Unit (Swift Testing) | Re-run the four existing `OverlapCore` suites after combining Firebase and local package references | Pass (36 tests, macOS) | 2026-11-05 |
| AC-01, AC-02 (service integration only) | Unit (temporary Swift 6 harness with injected authentication) | Sign-up/sign-in, bad email/password, duplicate account, stable UID after sign-out/sign-in, auth listener cleanup, account isolation, and existing email-based session ID migration without losing availability | Pass with fake service; not a live Firebase acceptance test | 2026-11-05 |
| AC-05 (T-19 session models & GridSpec) | Unit (Swift Testing) | `SessionTests`, `GridSpecTests`, `SessionCodeTests` in `OverlapCore`: session initialization, `Codable` round-trip, grid geometry, index/position mapping, DST wall-clock preservation, overlap semantics, invalid grid validation, code generation and normalization | Pass (16 tests; rechecked after main merge) | 2026-11-12 |
| AC-06 (T-19 invite links) | Unit (Swift Testing) | `InviteLinkTests` in `OverlapCore`: `overlap://join?code=CODE` URL generation, query parsing, normalization, invalid URL rejection, and invite message formatting | Pass (4 tests; rechecked after main merge) | 2026-11-12 |
| AC-07, AC-08 (T-19 session join & code rules) | Unit / Rules (Vitest + Emulator) | `SessionCodeTests` in `OverlapCore` and `rules.test.ts` in `code/firebase/tests/`: code normalization, join authorization, duplicate participant rejection, atomic transaction validation | Merged suite failed; repaired suite passed 2026-11-12 (see post-main review) | 2026-11-12 |
| AC-10 (T-21 group counts) | Unit (Swift Testing) | `GroupAvailabilityTests`, `HeatLevelTests`, `SyncStatusTests` in `OverlapCore`: counts add up across participants; outsiders, out-of-range and duplicate slots ignored; empty confirm counts as responded; invalid grid; `Availability` sorting and `Codable`; every `HeatLevel` bucket boundary; `SyncStatus` rule order | Pass (19 tests; 112 in `OverlapCore`, Linux, Swift 6.3); not yet run on macOS or Windows | 2026-11-18 |
| AC-09, AC-10 (T-21 session availability rules) | Rules (Vitest + Emulator) | `rules.test.ts`, "Session availability (T-21)": participants create, re-confirm, and confirm empty; participants get and list; non-participants and signed-out users can't read; no writing another participant's document, a mismatched `userId`, or as a non-participant; missing session denied; extra or missing fields, non-list or oversized `slots`, non-timestamp `confirmedAt`, unknown `source` rejected; 1344 slots accepted; no deletes | Pass (16 new tests; 56 in the file, Linux, Node 22). Weakening the read and participant checks makes 3 of them fail. | 2026-11-18 |
| AC-09 to AC-11 (T-21 Session screen state) | Unit (Swift Testing) | `SessionViewModelTests`: loading waits for both first snapshots; draft from the draft store, then confirmed slots, then empty; toggling saves the draft and is ignored in group mode or out of range; Confirm writes the sorted slots, clears the draft, and switches to group mode; other participants' confirms update the counts live; your other device's confirm replaces the draft only without unconfirmed changes; non-participants get no access; offline confirm shows saved locally, then saved; the draft survives a new ViewModel; rejected or signed-out confirms keep the selection and show an error. `SessionAvailabilityServiceTests`: fake service access rules, pending writes, input checks, listener cleanup, and both draft stores | Pass (20 new tests, with the 9 `FakeSessionServiceTests`, in a Linux check package with a Firestore stand-in, Swift 6.3). Planting two ViewModel bugs made 3 tests fail. Not yet run on macOS (`swift test --package-path code`) or in Xcode; `FirestoreAvailabilityService` compiled only against the stand-in. | 2026-11-18 |
| AC-13 (T-26 recommended times) | Unit (Swift Testing) | `RecommenderTests` in `OverlapCore`: fewer than two responded gives none; most free first and ties to the earlier slot; zero-count, past, and just-started slots skipped; limit of 3 and custom limits; invalid grid or mismatched counts; counts from `combine`. `SessionViewModelTests`: recommendations appear once two people confirm, update live with later confirms, and skip started slots with a fixed clock. `SessionGridFormatterTests`: the short row text | Pass on Linux, Swift 6.3: 7 new Core tests (119 in `OverlapCore`); 2 new ViewModel tests and 1 formatter test in a Linux check package with a Firestore stand-in. Planting three Recommender bugs (tie-break, started slot, one responder) made tests fail. Not yet run on macOS or in Xcode; the Best times rows in `SessionView` are not compiled or seen on a device yet. | 2026-11-19 |
| AC-18 to AC-20 (T-35 friends, Core) | Unit (Swift Testing) | `FriendsCoreTests` in `OverlapCore`: display names trimmed, collapsed and capped at 40; name suggestions from the email; emails trimmed, lowercased and validated; friends sorted by name then ID without duplicates; `UserProfile` and `FriendLink` JSON round trips | Pass on Linux, Swift 6.3: 7 new tests (137 in `OverlapCore`). | 2026-12-03 |
| AC-18 to AC-20 (T-35 friends, rules) | Rules (Vitest + Emulator) | `rules.test.ts`, "Friends and display names (T-35)": own profile only, 1–40 characters, no email field; one profile readable, no listing; email index only for your own lowercased sign-in email and not listable; adding a friend only as a two-sided batch, only to someone with a profile, never yourself, fixed fields; either friend removes both sides; the host adds one friend at a time, only friends, and joining by code still works | Pass: 79 tests (12 new) on the emulator, project `demo-overlap`, Node 22. Loosening three rules (host-friend check, two-sided batch, index listing) each made a test fail. Deployed to `overlap-b7f52` on Dec 3. The active rules matched GitLab main at verification. | 2026-12-03 |
| AC-18 to AC-20 (T-35 friends, app logic) | Unit (Swift Testing) | `FriendsTests`: new users are asked for a name with an email suggestion; saving ends the prompt and makes the email findable; invalid and offline saves show errors; renames from another device; adding by email is mutual, by name, and live; unknown, own, and malformed emails add nobody; a name is needed first; removing is two-sided; offline and signed-out changes refused; picked friends become participants and see the session on Home; a refused add is counted and the session still created; picks of removed friends dropped; only the host adds, only friends | Pass on Linux, Swift 6.3: 14 new tests, with the existing Start Session, session, Home, and Join tests (71 in a Linux check package with a Firestore stand-in). Two planted bugs (friends not added, one-sided remove) made tests fail. Not run on macOS or in Xcode; the SwiftUI screens and Firestore services were not built against the real SDK. | 2026-12-03 |
| AC-12 (T-19 session list) | Unit (Swift Testing) | `SessionListTests` in `OverlapCore`: upcoming session filtering by last day interval, exact boundary removal, sorting by start date and creation timestamp | Pass (2 original tests; malformed-grid regression added below) | 2026-11-12 |
| None (T-14 startup) | Manual (simulator smoke test) | iPhone 17 Pro: launch without `GoogleService-Info.plist`; login screen renders and process remains running | Pass | 2026-11-05 |
| AC-01, AC-02, AC-03 (live Firebase) | Manual | With the team's private configuration, create/sign-in to an account and inspect the corresponding `users/{uid}` profile; repeat across devices | Historical: configuration absent Nov 5. AC-01/AC-02 now pass in the Nov 19 live UI run; two-device AC-03 remains unverified. | 2026-11-05 |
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
| Security (T-19 rules) | Rules (Vitest + Emulator) | `rules.test.ts` in `code/firebase/tests/`: atomic session/code creation, non-participant read denial, self-only joining, finalSlot authorization, code listing denial, and deletion denial | Merged suite failed; repaired suite passed 2026-11-12 (see post-main review) | 2026-11-12 |
| None (T-15 calendar) | Manual | iPhone 18 Pro simulator, month grid by region: United States starts on Sunday (Nov 1 in the first column, 5 rows); United Kingdom on Monday (6 blanks, 6 rows); Egypt on Saturday (1 blank, 5 rows) | Pass | 2026-11-04 |
| None (T-15 calendar) | Manual | 375 pt width or Display Zoom shows the strip instead of the grid | Not run: no 375 pt simulator installed | — |
| AC-16 (T-15 calendar) | Simulator at the largest accessibility text size, dark mode: title, buttons, chips, legend, and notice wrap without truncating | Pass | 2026-11-04 |
| AC-16 (T-15 month grid) | Largest accessibility text size: the strip replaces the grid | Pass | 2026-11-04 |
| QR-02 (T-15 calendar) | VoiceOver walk-through of the Calendar tab | Not run | — |
| QR-01 (T-29, every screen) | Unit tests and grayscale screenshots: `SessionCellStateTests` (each slot's text says available, the count, final time, and "already started"). The light screenshots of Session (My Times and Group), Calendar, and Compare from the audit run were converted to gray (`sips`, Generic Gray profile) and reviewed: every state also shows a symbol, border, or text. The Color Filters setting on a device was not used. | Pass (simulator screenshots) | 2026-11-29 |
| QR-02 (T-29, every screen) | VoiceOver walk-through. Needs a person with VoiceOver on a device. The audit checks that every element has a label and the right traits, which is not the same as listening to each screen. | Not run | — |
| QR-03 (T-29, every screen) | XCUITest: `AccessibilityAuditUITests` checks every hittable app button on every screen is at least 48 × 48 pt and at least 8 pt from every other app button, grid cells included, and that tapping a text field's box above the text focuses it. Exceptions: navigation and tab bar buttons, and the compact date picker on Start Session (about 127 × 34 pt), which are Apple's controls. The spacing check measures the gap between nearest frame edges; it skips buttons partly under a navigation bar, the tab bar, or the Session bottom bar, which are checked once scrolled into view. Its first run failed only on grid cells scrolled under the Session bottom bar. | Pass, with the date picker exception | 2026-11-29 |
| AC-16 contrast (T-15 calendar) | Accessibility Inspector on the Calendar tab; grayscale filter | Superseded by the T-29 rows above | — |

## Devices and Configurations Tested

- Swift Package Manager (`swift test --package-path code/OverlapCore`), 9 test suites / 65 tests total (2026-11-05)
- Firebase Firestore Emulator (`firebase emulators:exec --only firestore --project demo-overlap "npm test"`) (2026-11-05)
- iPhone 18 Pro simulator (Xcode 27.1), light and dark, default and largest accessibility text size (T-15, 2026-11-04)
- iPhone 18 Pro simulator (Xcode 27.1), light, dark, default and largest accessibility text size: every screen, through `AccessibilityAuditUITests` (T-29, 2026-11-29)
- iPhone 17 Pro simulator, iOS 26.3 / Xcode 26.3, dark mode: Firebase/calendar integration startup (2026-11-05)

## Known Issues

- T-29: the compact date picker on Start Session is about 34 pt tall, under the 48 pt target. It is Apple's control and is left at its system size (design.md §2.3).
- T-29: VoiceOver was not walked through on any screen, and grayscale was checked only on simulator screenshots, not with Color Filters on a device. Both are for T-30.
- Root Calendar Compare queries are denied by T-19's owner-only read policy. Shared access needs
  an explicit policy and a matching query/service implementation.
- Session/Friends screens still use local session data; the active M3 service/UI tasks remain open.
- Reviewed main rules were deployed and verified on Nov 18; see the live deployment section below. Historical Nov 12 deployment limitations are superseded by that result.

## Firebase integration review (2026-11-12)

Historical review against `716e1fb`, before the T-19 merge. The current policy diagnosis and test
results are in [the post-main review](#post-main-consistency-review-2026-11-12) below.

Reviewed the current `main` implementation with the local, ignored Firebase configuration for
`overlap-b7f52`. The checks below were run by the assistant. Live checks used isolated temporary
accounts, not a student's account. Both verification accounts and their `users` and `availability`
documents were deleted after each run; all cleanup requests succeeded.

| Area | Check | Result |
|------|-------|--------|
| Core calendar logic | `swift test --package-path code/OverlapCore` | Pass: 70 tests |
| Calendar and Compare state | `swift test --package-path code` | Pass: 38 tests |
| Repository Firestore rules | Existing Vitest suite against the local Firestore emulator | Pass: 12 tests; these test the checked-in rules, not the deployed rules |
| iOS build | Debug simulator build using the local Firebase plist | Pass; existing Copy Bundle Resources warning for the source `Info.plist` remains |
| Live Authentication | Create accounts, sign in again, restore the same UID, reject an incorrect password | Pass through the Firebase REST API |
| Live account profiles | Create/read the owner's `users/{uid}` document; deny another account's read | Pass |
| Live Calendar storage | Save multiple dates, read back exact minute values, merge one date without losing others, clear one date while retaining another | Pass |
| Live Calendar isolation | Deny signed-out reads and another user's writes | Pass |
| Live availability comparison | Read the verification account's availability from a second signed-in account; query availability filtered to a verification UID | Fail: HTTP 403; even the owner's query filtered by `userId` is denied |
| Live session-code lookup | Read an unused verification code | HTTP 404, rather than the deny expected from the checked-in M2 rules; this does not verify creation or joining |
| Sessions and Friends | Trace the existing screens through `SessionStore` | Local-only: sessions are saved in `UserDefaults`; Friends is derived from those local sessions, not Firestore |

### Open integration work

- **T-19 / T-21:** Inspect the deployed Firestore rules with project administrator access before
  changing them. Their behavior differs from the checked-in M2 rules: the repository allows
  signed-in availability reads/listing and denies session-code reads. The live project rejects
  the tested availability queries and permits lookup of the unused session code. Do not deploy
  the older rules over an unknown live ruleset: that could remove session functionality or
  broaden access unintentionally.
- **T-20 / T-22:** Start/Join, session availability, and Friends still use the phone's local
  `PlanningSession` data. A session created on one device cannot currently be joined by another
  device through this implementation. Friends derived from shared Firebase sessions requires
  the M3 integration; design.md §4.9 currently leaves Friends as mock UI.
- These REST checks do **not** verify Firebase SDK snapshot delivery, UI taps, offline queues,
  force-quit/relaunch behavior, cross-device live updates, Apple Calendar import, or notifications.
  Those need separate checks after the relevant implementation and deployed rules are aligned.
- No Firebase administrator session was available locally. No rules, indexes, or existing user
  data were changed in the live project.

### Calendar recovery fixes (2026-11-12)

After the review, Kush limited implementation to Calendar/Firebase and requested only a report
of the session/Friends gaps. The fixes on `fix/T-21-calendar-firebase-recovery`:

- Track failed writes per calendar day and ignore completions for older revisions. A success on
  Tuesday can no longer hide a failed Monday save, or overwrite the status of a newer Monday edit.
- Preserve unacknowledged edits when a matching snapshot is only from the local cache.
- Offer **Try again** after a Calendar save/listener failure. Retry replaces the failed listener
  and replays unacknowledged day patches, including clears, while preserving other remote dates.
- Remove registrations supplied after cancellation, make cancellation idempotent, and invoke SDK
  removal outside the lock. Compare installs its stream termination handler before registering.
- Ignore queued callbacks from a listener replaced by a retry.

Verification: **51 app-logic tests and 70 Core tests passed**, including 13 new recovery/lifecycle
tests (7 sync-state, 5 listener cleanup, 1 view-model retry). The final simulator build passed.
Changed Swift files pass strict formatting; the recursive format check still reports existing
warnings in unrelated files. SDK-independent tests exercise the production state used by the
Firestore store; they do not simulate a deployed rules change or prove live SDK/offline behavior.
The live comparison permission failure remains open; client retries do not grant access that the
deployed rules deny. Session and Friends implementations were not changed.

## Post-main consistency review (2026-11-12)

The initial fetch found `ba9c9aa`, merging T-19's Core session/grid/code/invite/list models and
session/code rules. During the review, main advanced to `8ebb5e5`, which also merged Calendar
recovery MR !44. The follow-up fixes are now on `fix/T-19-firebase-consistency` based on `8ebb5e5`.
Its base has the same source tree as the combined version tested during this review. Existing
uncommitted Xcode project and string-catalog edits were retained.

### Reproduced and corrected

- The merged rule suite had **8 failed and 11 passed tests**. `assertSucceeded` is not an exported
  helper; it must be `assertSucceeds`. Two account/calendar cases also updated nonexistent documents.
  They now create records first and use the Calendar fields actually written by the app.
- T-19 removed Calendar write validation. New regression tests showed malformed shape, spoofed
  metadata, invalid timestamps, and extra fields being accepted. Restored the existing five-field
  Calendar contract while retaining T-19's owner-only read policy.
- Session creation did not require its reverse code mapping. Added `getAfter` validation of the
  matching code document, alignment with the Core code alphabet, and date/zone string checks.
- `SessionList.upcoming` could call a preconditioned geometry method on malformed decoded grids.
  It now skips invalid grids before evaluating intervals; regression cases cover bad zones/dates,
  zero slot length, and zero day count.
- Updated design.md, plan.md dependency status, and README check availability to match the merged
  implementation. Session availability subcollection rules and native Xcode test targets remain
  planned work; the root-calendar sharing policy is not silently broadened.

| Check | Result |
|-------|--------|
| Repaired helper/fixtures plus new regressions, against original merged rules | 14 failed / 26 passed, confirming missing validation and atomicity |
| Corrected rules in demo Firestore emulator | **40 passed** |
| Core including T-19 and malformed-grid regression | **93 passed** (the new parameterized test exercises four malformed grids) |
| Calendar/app logic including recovery | **51 passed** |
| Debug iOS simulator build, local ignored Firebase configuration | **Pass** |
| Strict format lint for changed Swift files; diff whitespace checks | **Pass** |

### Live Firebase result and remaining gaps

Fresh disposable-account REST checks confirmed working sign-up/sign-in, profile ownership,
Calendar save/read/partial merge/clear, and write isolation. Root-calendar reads from another
account and collection queries remain denied, consistent with the newly merged private-read policy.
An unused session-code lookup returns 404, consistent with the new lookup rule. A malformed
verification calendar document was accepted with HTTP 200: **the deployed write-validation bug
remains until the reviewed rules are deployed**. The test record was restored and every temporary
profile/calendar document and authentication account was deleted successfully.

No rules were deployed and no existing user records were changed. A Firebase project administrator
must review and deploy the corrected rules after approval. The current Compare query still needs
an agreed sharing/access model. Sessions and Friends remain local-only because adding Core models
and backend rules does not implement their service/UI wiring. Live SDK listeners, offline queues,
manual UI interaction, physical devices, and real cross-device sessions were not verified here.

## Live rules deployment and backend verification (2026-11-18)

With the student's explicit approval, deployed the reviewed rules from main `db8382b` to
`overlap-b7f52`. They exactly matched the local snapshot passing all **56 rules emulator tests**.
Rules compilation/deployment succeeded; the published release was read back and matched the
reviewed source exactly (2026-11-19 00:46 UTC, November 18 locally). The prior release was
backed up locally before deployment. This supersedes the historical deployment gaps above.

Twelve live checks with the Firebase JavaScript SDK passed:

- Authentication signup and own-profile creation.
- Calendar day merges preserve previously saved dates; another user cannot read those private marks.
- Atomic session/code creation and denial of non-member session reads.
- The host receives a live membership update; repeated joining keeps exactly one membership.
- The participant's `arrayContains` session query succeeds.
- Participants can save/read shared availability and cannot overwrite another person's record.
- The host's final time is shared; a guest cannot change it.

Both temporary accounts and all seven temporary documents were deleted successfully. No existing
user records were edited. These are backend-contract checks with the JavaScript SDK; they do not
prove Swift adapter behavior, two-device/offline persistence, share-sheet interaction, or the
app's complete acceptance flows. Native checks follow in T-20/T-24.

### Native session adapter check (2026-11-18)

The explicitly opted-in `NativeFirebaseVerificationTests` ran through the real Swift Firebase
adapters against overlap-b7f52 on the dedicated iPhone 17 / iOS 26.3 simulator. It verified host
creation, membership-only reads, normalized and idempotent guest joining, both users' session
lists, guest availability acknowledgement, and the host reading the shared membership/availability.
The test passed. Its two temporary accounts and five created documents were removed, with cleanup
verified separately. No existing user data was modified. The temporary scheme is ignored and removed
after verification; default shared-scheme runs skip live testing.

To repeat deliberately, use a dedicated simulator with local Firebase configuration, set the Test
action's `OVERLAP_FIREBASE_LIVE_CHECKS` environment variable to `1`, and run only
`OverlapTests/NativeFirebaseVerificationTests`. The test writes
`Documents/NativeFirebaseVerification.json` in that simulator's app container before it creates
accounts. Use Firebase administrator access to remove the listed test accounts, their `users`
documents, and the session/code/availability documents, verify their absence, then remove the
manifest. If signup or creation fails partway, look up the unique attempted emails and sessions
hosted by their UIDs as well. Never enable this environment variable in CI or normal test runs.
Two-device UI, offline force-quit behavior and physical-device checks remain pending.

### T-24 handover to T-23: native test command

The committed shared `Overlap` scheme now contains the hosted unit and UI targets. From the
repository root, choose a simulator installed on the macOS runner (`xcrun simctl list devices available`):

```bash
mkdir -p test-results
xcodebuild \
  -project code/Overlap.xcodeproj \
  -scheme Overlap \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -parallel-testing-enabled NO \
  -resultBundlePath test-results/Overlap.xcresult \
  test
```

Use the runner's available iPhone name, or `platform=iOS Simulator,id=<UDID>`, and a fresh result
bundle path for each run. Upload `test-results/*.xcresult` as job artifacts even on failure. This
same command structure was verified locally on iPhone 17 / iOS 26.3 with a dedicated simulator ID;
execution on a GitLab macOS runner has not been verified. Ordinary tests select fake services and
do not need Firebase credentials. Never set `OVERLAP_FIREBASE_LIVE_CHECKS` in CI. A physical-device
or live-backend check is separate from this command.

The pipeline remains Zachary's T-23 work / MR !46; this handover does not edit its CI configuration
or credentials. The existing repository-wide formatting findings are still a separate T-23
requirement, as design.md §5.6 already records. The handover in !64 is merged. Integrated grid
coverage is now verified as recorded below; the final integration MRs still need teammate review.


### T-24 final integration after T-22 (2026-11-19)

Tested main `a4a52e1` with the portable manifest repair (!66) and the extended grid UI test.
The merged T-22 removal of `SessionEntryViewModel` and addition of Home/formatter tests broke the
portable target's explicit source list. Updating the manifest restores all **112 portable app
tests** without manifest warnings; **112 Core tests** also pass.

The shared native scheme executed **112 passing unit tests**, with the live Firebase test skipped
by default, and five passing UI cases (launch, signup, Start/Home, Join/Home and pending invite).
The new grid reload assertion initially assumed My Times, but confirmed sessions intentionally
reopen in Group. After explicitly selecting My Times, the affected grid test passed its targeted
rerun with zero failures: toggle on/off, Confirm, 1 of 2 free/responded, reopen saved selection,
disabled unchanged Confirm, remove the last mark, then Confirm to 0 of 2 free while still 1 of 2
responded. The other five UI tests were unchanged after their passing run.

Local result bundles: `/tmp/overlap-t24-final.xcresult` retains the initial grid test assumption
failure; `/tmp/overlap-t24-grid-recheck.xcresult` records the corrected grid pass. These are local
artifacts, not repository files. Verification used iPhone 17 / iOS 26.3 with fake services; it does
not prove relaunch persistence or live two-device behavior. Existing backend verification above
remains separate. No live records or rules were changed in this session.

Strict formatting of changed Swift files and whitespace checks pass. The required recursive
format check still reports existing diagnostics in unchanged files (650 output lines locally);
it is not a clean repository-wide formatting result. T-23 retains that work and runner validation.
The final integration MRs require teammate review and merge before T-24 is marked done.


### Full app / Firebase verification on merged main (2026-11-19)

Original main was fast-forwarded to `f27c38c`, containing !66 and !67. Its existing two local
Xcode/catalog edits were preserved, and verification used an isolated worktree with local ignored
Firebase configuration. The published Firestore rules were read back and exactly matched main;
no deployment was needed. All 56 emulator rules tests passed again. During verification, main
advanced to `33d1937` with CI and planning changes only; no app, test, Core or rules source changed.
Those changes were integrated while preserving the team's M4 plan and completed-task ownership.

The full default native run passed **112 unit and six UI tests**, zero failures. The native live
case and new UI live case skipped by default (120 discovered, 118 passed, two skipped). Portable
app and Core tests each passed 112 tests. Existing recursive format diagnostics remain in unchanged
production files; changed test sources pass strict formatting.

Fourteen live JavaScript SDK contract checks passed, including another client's availability
snapshot within five seconds and correct combined counts `[1, 2, 0, 1]`. Auth, Calendar merges and
privacy, atomic create/code mapping, membership access, idempotent join, account session queries,
shared availability ownership and host-only final-time writes also passed. This used independent
Firebase clients, not two simultaneously open device UIs. Both probe attempts cleaned up their two
accounts and seven documents, and absence was verified after each.

The expanded native Swift integration case passed: existing auth/session checks plus Calendar
merge/clear, pending writes while Firestore networking is disabled, reconnection acknowledgement
and combined counts. The first live UI attempt opened the activity sheet but incorrectly expected
a Close button. Its failure hierarchy showed ActivityListView with Copy. The corrected test uses
that local action without sending an invitation. Three temporary accounts and ten documents from
the first native/UI attempt were removed and verified absent before rerunning the UI case.

The corrected production-backend UI case passed with zero failures on iPhone 17 / iOS 26.3:

- Host signup, session creation, displayed code, real system share sheet and Copy.
- Host marks and confirms; guest signs up, joins using a lowercase hyphenated code and confirms.
- Group shows 2 of 2 free; the guest relaunches the app and opens the same saved session.
- Wrong host password is rejected; correct sign-in restores the session and both counts.
- Sessions opens the same record; Friends shows its currently implemented empty state.
- A future personal Calendar slot is marked, server-saved and still selected after app relaunch.
- Final sign-out returns to Login.

Administrator reads verified both UI-created accounts, two session participants, both slot-0
availability documents and the Calendar mark on the real server. The final two accounts and seven
documents were removed, with all accounts and documents verified absent. No existing user records
were changed. Private live schemes were removed after testing; shared Run/Test behavior is unchanged.

Local result bundles are `/tmp/overlap-full-app-default.xcresult` (default pass),
`/tmp/overlap-full-app-live-v2.xcresult` (native pass and initial UI sheet-assumption failure),
and `/tmp/overlap-full-app-live-ui-v3.xcresult` (corrected UI pass). CLI reauthentication succeeded
under ksarora@wisc.edu. Configuration, credentials and generated results are not committed.

**Remaining product gaps:** Friends has no backend/list implementation. The personal Calendar
Compare collection query remains denied by the private-read rules; shared-session Group is the
working comparison flow. MR !68 corrects the Calendar notice so it no longer promises private-mark
comparison. Calendar import (T-25), recommendations (T-26), final-time/notification UI (T-27) and
actual reminder scheduling are not implemented; the current reminders toggle only saves a preference. (Recommendations, T-26, were merged after this review in !71; see the AC-13 row above.)

Physical devices, two simultaneously open phone UIs, actual invitation delivery, VoiceOver,
largest-text layouts and app relaunch while the entire device is offline still need hands-on
verification. SDK network-disabled queue tests and online force-quit/relaunch tests do not establish
those separate behaviors. CI runner execution and existing global formatting findings remain T-23. The newly merged starter
pipeline enables Core and nonblocking formatting; its rules, iOS and deployment jobs are commented out.

## T-27 basic host selection (Nov 19)

Host-only Group cells and recommendation Pick actions open a confirmation dialog. Cancellation does not write. Confirmation rechecks authentication, slot bounds and the clock before using the existing session service. Rejected writes show an error and can be retried. Four new ViewModel tests cover these paths, including updates seen by another participant. All 119 portable tests and the iPhone 17 / iOS 26.3 simulator build passed. Native interaction and live Firebase checks are recorded in the following display/editor increments; physical devices have not been verified. Notifications remain pending the team decision.

## T-27 shared final-time display (Nov 19)

The Session banner displays the final interval in the session time zone for every participant. The host can pick another slot. Existing Home rows already display the chosen start time. Tests cover malformed slot values and Home's listener receiving another user's finalization and later changes. All 121 portable tests passed. `SessionFlowUITests.testHostConfirmsFinalTimeAndSeesItOnHome` covers dialog cancellation, confirmation and reopening from Home; native interaction results follow in this section.

Native interaction first run: the iOS 26 compact confirmation popover omits the Cancel row. Updated the test to tap outside in that presentation; the combined editor increment reruns this path. All 119 Core tests passed.

## T-27 Apple event editor (Nov 19)

Add to Calendar is available to every participant when the shared session contains a valid final slot. It opens `EKEventEditViewController` with an immutable snapshot of the meeting title, slot start/end and session time zone. It does not request read permission, read existing events or save without the user's action. Calendar import remains T-25.

All 123 portable app logic tests passed, including bounds checks and a custom 60-minute session in Asia/Kolkata. The native test compiles the production EventKit bridge and exercises the new final-time flow. Native execution results are recorded below.

Manual follow-up after review/merge: with two signed-in devices in one session, have the host choose and change a future Group slot or recommendation. Check the participant's banner and Home row. On either device, open Add to Calendar, inspect the start/end and time zone, cancel, then reopen and save if desired. Automated tests cancel to avoid creating personal calendar events. Final-time push delivery is tracked under T-33. See the device verification steps below.

Final combined result: **passed** on iPhone 17 / iOS 26.3. The native UI test confirmed cancellation makes no write, confirmed the time, checked the banner and Home row, reopened the session, opened Apple's New Event editor with the meeting title and cancelled back to the session. Native unit tests passed (the opt-in live Firebase check was skipped). The final confirmation uses an alert so Cancel stays explicit; the tagged alert action exposes nested accessibility buttons on iOS 26, so the test targets the inner button. All changed Swift files pass strict formatting; recursive lint retains the same 650 baseline diagnostic lines. Physical-device calendar saving and live two-device Firebase interaction remain manual follow-ups.

## T-32 icon consistency follow-up (Nov 20)

The app uses the documented blue-and-green calendar artwork for its launcher icon and sign-in logo. The simulator build and direct asset compilation passed. AppIcon is an opaque 1024 × 1024 PNG; AppLogo matches the existing transparent XCodeIcon.png export byte for byte. Built metadata selects AppIcon for iPhone and iPad. Installed and launched on iPhone 17 / iOS 26.3 with fake services and visually checked the sign-in logo. LoginView passes strict formatting, and recursive lint retains 650 baseline diagnostic lines. Physical-device and Release-build execution were not verified. No new behavior tests were added for this asset-only change.

### T-33 final-time push delivery (T-27, GitLab #23)

Run `npm --prefix code/firebase/functions test` for the recipient and final-slot change tests.
From `code/firebase`, run the Firestore rules suite with
`firebase emulators:exec --only firestore --project demo-overlap "npm test"`.
The rules tests check that a signed-in account can register and remove only its own push devices.
On Dec 2, the simulator build passed, all four Cloud Function unit tests passed on Node 22,
and all 66 Firestore rules tests passed. The Functions emulator loaded `onSessionFinalized`.

On Dec 2, Firebase accepted the development APNs key for `edu.wisc.overlap`.
The push registration rules were deployed, and the Cloud Functions API reported
`onSessionFinalized` active with a Firestore update trigger on `sessions/{sessionId}`.

Device verification is still pending. Run a signed development build with the
Push Notifications capability on a host and participant device. Create and join a test
session, allow notifications when prompted, and confirm registration at
`users/{uid}/pushDevices/{installationID}`. Put the participant app in the background, choose a
future slot, and confirm that the participant gets a notification and the host does not. Repeat
with the participant app closed and a different slot. Open Overlap and verify the session banner
and Home show the new time. Also verify a denied notification permission only affects alerts,
and sign out on the participant device before confirming another time to check registration
cleanup. Simulator and emulator runs do not establish APNs delivery.

### T-34 Calendar busy blocks and new session drafts

The iOS unit tests cover separate Busy and Free marks, default prefill and opt-out, and keeping the
prefilled draft unshared. The local Firestore rules suite verifies that only the owner can read and
write busy blocks. The busy calendar rules shipped with the Dec 3 Firestore release.
Device verification is still pending. Verify that a busy block persists after relaunch, the Start Session preview reflects the selected
date range, and the matching My Times slot is unselected. Toggle that slot in My Times, confirm,
and verify the Calendar busy block stays unchanged. Also verify the Free view still shows marks
created by older app versions.

### T-36 delete or leave a session

The iOS unit suite passed 161 tests and the Firestore emulator suite passed 81 tests.
The new cases verify that leaving removes only the caller and their confirmed availability,
that a non-host cannot delete, and that the host can atomically delete a 200-member session
with its join code and availability.

After the reviewed rules are deployed, test on two devices. As a participant, leave a session
after confirming availability and verify your Home list and the host's group counts update.
Rejoin using the same invite code. Then delete the session as host and verify it disappears
for both accounts and its invite code is rejected. Cancel each confirmation once to check
that it leaves the session unchanged.
