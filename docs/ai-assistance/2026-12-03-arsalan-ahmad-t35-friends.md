# T-35 Friends and Display Names

| Field | Detail |
|-------|--------|
| Date | 2026-12-03 |
| Student | Arsalan Ahmad |
| Assistant | Claude (Claude Opus 5.5), working on a copy of Arsalan's local clone |
| Tasks | T-35 (new; the Friends half of T-28) |
| Branches and MRs | `feature/T-35-friends`, local only when this entry was written |

## What the Assistant Did

- Asked Arsalan four design questions. He chose adding friends by email, and a display name entered at first sign-in and editable later, shown instead of the email. He left two unanswered; the assistant assumed adding is instant and mutual, and picked friends are added to a new session directly. Arsalan then confirmed the session code and **Send Invite** stay as they are.
- Checked the current `main`: T-28 (Friends and Compare) is assigned to Zachary Fitzpatrick with no Friends work started, so the work became a new task, T-35, with a note on T-28.
- Wrote the design first: US-08 and AC-18 to AC-20 in spec.md, design.md §4.10 (data, rules, services, screens) with a pointer from §4.9, and the T-35 row in plan.md.
- `OverlapCore`: `UserProfile`, `FriendLink`, `DisplayName`, `EmailAddress`, and `FriendList`, each in its own file, with `FriendsCoreTests`.
- Firestore rules: `profiles/{uid}`, `emailIndex/{email}`, `users/{uid}/friends/{friendId}`, and a new `sessions` update case for the host adding one friend at a time. Added 12 emulator tests.
- App services: `ProfileService`, `FriendService`, and `FriendError`, with fakes (`FakePeopleDatabase`, `FakeProfileService`, `FakeFriendService`) and Firestore implementations (`FirestoreProfileService`, `FirestoreFriendService`, `FirestorePeopleStream`). Added `addParticipant` to `SessionService` (fake and Firestore), with a default implementation so existing test doubles still compile. `AppServices` gained `profiles` and `friends`, with defaults for hand-built instances.
- ViewModels: `ProfileViewModel`, `FriendsViewModel`, and `FriendMessages`, plus friend picking in `StartSessionViewModel`. Added 14 tests in `FriendsTests`.
- Screens: the first-time name prompt (`NameSetupView`, shown from `RootView`), the name field in Account, Home's greeting, the Friends tab (add by email, list by name, **Plan**, remove with confirmation), and the friend picker and "Added to this session" list on Start Session. Added 42 strings to `Localizable.xcstrings`.
- Added a DEBUG-only `-skipNamePrompt` launch argument and passed it in the three UI tests that sign up, so they still reach Home. Kept "No friends yet" as the empty-state title, which the live UI test looks for.
- Edited teammates' files: Kush Arora's session services, `StartSessionViewModel`, `StartSessionView`, `OverlapApp`, and UI tests; Vincent Zhou's `SignedInTabs`, `HomeView`, and `AccountView`. Each edit has a citation comment.
- Updated `code/Package.swift` and docs/TESTING.md (three rows).

## What the Student Did

- Asked for a complete friends list with a friend ID per user and inviting friends at Start Session, and answered the design questions.
- Opened the project in VS Code and pulled `main` before the work started.
- Creates the branch, and commits, pushes, and opens the merge request.

## Verification

- `swift test` in `code/OverlapCore` on Linux with Swift 6.3: 137 tests passed (7 new).
- Rules: `firebase emulators:exec --only firestore --project demo-overlap "npx vitest run tests"` on Linux with Node 22: 79 tests passed (12 new). Loosening three rules in a scratch copy (host-friend check, two-sided batch, index listing) made a test fail each time; the rules were restored.
- App logic: the non-SwiftUI app files (services, fakes, ViewModels) and the Firestore files were built in a Linux check package with a stand-in for the Firestore API, with no warnings. 71 tests passed: the 14 new `FriendsTests` and the existing Start Session, session service, session availability, `SessionViewModel`, Home, and Join tests. `SessionImportTests` was left out because it needs EventKit. Two planted bugs (friends not added, one-sided remove) made tests fail.
- `swift format lint` printed no warnings for the new and changed Swift files.
- Not verified: the SwiftUI screens and the app were not compiled or run (no Mac). The Firestore services were compiled only against the stand-in. The UI tests, including the accessibility audit, were not run. The new rules are **not deployed** to `overlap-b7f52`, so the live app can't use Friends until they are.

## Follow-Ups

- Build in Xcode and run the unit and UI tests on a Mac; try the flow on two accounts: name prompt, add by email, see each other by name, pick a friend on Start Session, and check it appears on their Home.
- Deploy `code/firebase/firestore.rules` to `overlap-b7f52` after review (project administrator).
- Existing accounts get the name prompt on their next sign-in, which also adds their email to the index.
- `code/Package.swift` doesn't list `CalendarService.swift` or `FakeCalendarService.swift`, which `AppServices` uses since T-25a; this was already the case before T-35.
- Tell Zachary Fitzpatrick that T-35 covers the Friends half of T-28.
