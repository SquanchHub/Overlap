# T-17 Firebase Availability and Compare Screen

| Field | Detail |
|-------|--------|
| Date | 2026-11-05 |
| Student | Arsalan Ahmad |
| Assistant | Claude (Claude Opus 5.5), working in Arsalan's local clone |
| Tasks | T-17 |
| Branches and MRs | `feature/T-17-firebase-availability`, based on `main` after T-14 (MR !25) merged; local only when this entry was written |

## What the Assistant Did

- Reviewed the unmerged `FirebaseAuth` (T-14) and `feature/T-15-*` branches at Arsalan's request, and trial-merged them in a scratch clone.
  - Found that `FirebaseAuthService.authStateChanges()` doesn't compile in Swift 6 mode, because `if let handle` binds a non-optional value and the `@Sendable` `onTermination` closure captures it.
  - Found that `FirebaseApp.configure()` is called in both `OverlapApp.init()` and `AppDelegate`. Firebase's source raises "Default app has already been configured" on the second call.
  - Found that the two branches conflict in `project.pbxproj`, which needs a hand merge.
  - These were reported to Arsalan, not changed.
- Reviewed Kush Arora's T-14 merge resolution (MR !25) after it landed in `main`. It fixes both blocking issues. Found that T-17's local changes conflicted with it only in `OverlapApp.swift`, and re-applied T-17's three changes there (`Route.compare`, the Calendar tab's store, the Compare destination) on top of Kush's version.
- Explained that Vincent Zhou's stacked T-15 MRs had merged into each other rather than into `main`, and that one MR from `feature/T-15-calendar-screen` to `main` would bring all of T-15 in. Arsalan merged the T-15 work into `main`.
- Updated `design.md` before writing code:
  - Added §2.6 Compare and §4.8 Calendar availability: the `availability/{uid}` schema, write and read paths, comparison rules, the time zone limitation, the M2 security rules, and the temporary wiring.
  - Added rows to §3, §4.1, §5.2, §5.3, §5.4, and §6, a note in §4.2 on which rules are deployed in M2, and the new files to §5.1.
- `OverlapCore`:
  - Added `Models/UserAvailability.swift` and `Logic/AvailabilityComparison.swift`.
  - Added `AvailabilityComparisonTests.swift` and `UserAvailabilityTests.swift`, 15 tests in all.
- Firestore rules and tests:
  - Replaced the deny-all placeholder in `code/firebase/firestore.rules` with owner-only `users/{uid}` and the `availability/{uid}` rules from design.md §4.8. Everything else is still denied.
  - Added `code/firebase/tests/rules.test.ts`.
- App target:
  - New protocols: `Services/Protocols/AvailabilityDirectory.swift` and `MarksSyncReporting.swift`.
  - New services: `Services/AvailabilityServices.swift` and `Services/Fake/FakeAvailabilityDirectory.swift`. Under `Services/Firebase/`, `FirestoreDayMarksStore.swift`, `FirestoreAvailabilityDirectory.swift`, and `ListenerBox.swift`.
  - The Firebase files were first wrapped in `#if canImport(FirebaseFirestore)` so the branch could merge before T-14. After Kush Arora merged T-14 (MR !25) on 2026-11-05, the guards were removed. `AvailabilityServices` now falls back to the fakes when `FirebaseApp.app()` is nil.
  - New view model and views: `ViewModels/CompareViewModel.swift`, and `Views/Compare/CompareView.swift`, `ComparePeopleList.swift`, and `OverlapSlotsView.swift`.
  - Changed existing files:
    - `CalendarViewModel` gained `syncStatus`, and `CalendarView` gained a save-status note and a **Compare with others** button.
    - `CalendarDayBadge` gained `.overlap(count:)`, which `CalendarDayCell` now handles.
    - `OverlapApp.swift` gained `Route.compare`, and the Calendar tab now gets its store from `AvailabilityServices`.
  - Added the new `calendar.*` and `compare.*` strings to `Localizable.xcstrings`.
- Added `code/OverlapTests/CompareViewModelTests.swift` (8 tests).
- Recorded results in `docs/TESTING.md` and updated the T-17 row in `plan.md`.

## What the Student Did

- Asked for the T-17 work item to be reviewed and for a list of what was needed before starting.
- Chose a Firestore-backed `DayMarksStore` in place of waiting for T-16, and a checklist of accounts for the demo.
- Asked for the T-14 and T-15 branches to be reviewed before merging. Merged T-15 into `main` on GitLab and pulled.
- Creates the branch, commits, pushes, and opens the merge request.

## Verification

- `swift test` in `code/OverlapCore` on Linux with Swift 6.3: 51 tests in 6 suites passed. These are Vincent's 36 tests plus the 15 new ones. Not yet run on macOS or Windows.
- Rules tests: `firebase emulators:exec --only firestore --project demo-overlap "npx vitest run"` on Linux with Node 22, Firestore emulator v1.22.0 and Vitest 5.1: 12 tests passed. `package.json` asks for Node 24.12 or later, which wasn't available.
- Linux type-check: the non-UI app files were compiled on Linux in Swift 6 mode in a scratch package, with no errors or warnings. That covers `CompareViewModel`, `CalendarViewModel`, the protocols, the fake and in-memory services, `AvailabilityServices`, and the three Firebase files. A hand-written stand-in for the Firestore API, matching the signatures used, took the place of the real SDK. `CompareViewModelTests` passed there: 8 tests.
- After the guards were removed, the same Linux check passed again, with a stand-in for `FirebaseCore` as well.
- `swift format lint` printed no warnings for the new and changed Swift files. The output was checked, not only the exit code.
- **Not verified:**
  - The SwiftUI views (`CompareView`, `ComparePeopleList`, `OverlapSlotsView`, and the `CalendarView` and `CalendarDayCell` changes) and `OverlapApp.swift` were never compiled, since there was no Xcode.
  - The Firebase files were never compiled against the real Firebase SDK.
  - Nothing was run on a simulator or device, and the app never ran against a real Firebase project.
  - The rules were not deployed.

## Follow-Ups

- Build on a Mac and run the manual T-17 checks in `docs/TESTING.md`.
- Deploy `code/firebase/firestore.rules` to the team's Firebase project, and replace `demo-overlap` in `.firebaserc` with the real project ID.
- The Xcode project has no unit-test target, so `code/OverlapTests` isn't compiled yet.
- Team decision for M3: keep personal `availability/{uid}` documents next to session availability, or drop them. Narrow the availability read rule to session participants.
- Add the CS407 policy's in-code citation to the AI-assisted Swift files, if the team settles on a format.
