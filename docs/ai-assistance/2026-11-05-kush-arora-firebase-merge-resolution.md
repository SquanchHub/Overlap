# Firebase Authentication Merge Resolution

| Field | Detail |
|-------|--------|
| Date | 2026-11-05 |
| Student | Kush Arora; original authentication implementation by Zachary Fitzpatrick |
| Assistant | Codex (GPT-6) |
| Tasks | T-14 integration; verification against merged T-15 calendar work |
| Branches and MRs | `FirebaseAuth`, [MR !25](https://git.doit.wisc.edu/cdis/cs/courses/cs407/fa2026/teams/T_10/T_10-project/-/merge_requests/25), open at verification and prepared for merge at Kush's request |

## What the Assistant Did

- Fetched GitLab and identified !25 as the only open MR. Merged the latest `main` into Zack's source branch without rewriting its history.
- Resolved the Xcode project conflict by retaining FirebaseAuth, FirebaseCore, FirebaseFirestore, and the local OverlapCore package, including the existing duplicate-output exclusions. Preserved the Calendar tab and calendar/core implementations from `main`.
- Corrected Firebase startup ordering and duplicate configuration. Kept `-useFakeServices` explicit, and made absent private Firebase configuration produce an unavailable sign-in service instead of a launch crash.
- Fixed the Firebase 11 SDK error-code mapping and auth-listener handle compatibility. Moved the shared error type to the protocol layer, injected authentication into `SessionStore`, prevented stale auth events from restoring a signed-out user, and removed the listener's store retention cycle.
- Made the explicit fake authentication service keep stable account UIDs and reject unknown, duplicate, or incorrect credentials. Protected its shared state with a lock.
- Preserved earlier local sessions by migrating matching email-based host/participant IDs to the authenticated UID, retaining availability.
- Captured the submitted login form while an auth request is running and disabled mode switching until completion.
- Documented the startup/migration contract, localized the new error messages, and recorded checks in `docs/TESTING.md`. Kept T-14 active because live Firebase verification is still outstanding.

## What the Student Did

- Kush asked for Zack's conflict to be resolved, pending MRs merged, and local `main` synchronized with GitLab before starting his own work.
- Zack authored the original authentication/profile implementation on `FirebaseAuth` (commit `826f224`), which this integration preserves.
- No manual teammate review or live Firebase test was observed during this session.

## Verification

- Xcode project and package-reference checks passed: all four products are linked and Debug/Release resource exclusions are intact.
- Built the combined app for iOS Simulator with Firebase SDK 11.15.0 and Swift 6. The first build found an incompatible `AuthErrorCode.Code` reference; it was corrected and the build passed.
- Existing `OverlapCore` tests passed: 36 tests in four suites. Calendar and core source files are unchanged from the latest `main` used for the merge.
- A temporary Swift 6 harness passed authentication validation, stable UIDs, duplicate/wrong credentials, account isolation, session persistence, email-to-UID migration, and store/listener cleanup checks. It uses the injected fake service and does not verify the remote Firebase project.
- Installed and launched the combined app on iPhone 17 Pro / iOS 26.3 without private Firebase configuration; visually inspected the login screen and confirmed the process stayed running.
- Changed Swift files passed `swift format lint --strict`; the diff passed whitespace checks.
- Builds needed temporary SwiftPM/module caches because the environment restricted the default user cache. Firebase dependencies were fetched for verification.
- Not verified: real Firebase sign-up/sign-in, Firestore profile writes, deployed security rules, cross-device sync, physical-device signing, or full UI interaction. `GoogleService-Info.plist` is absent and remains untracked. No Firebase project data or hosted rules were changed.

## Follow-Ups

- Push this resolved merge with the session entry, merge !25, and verify that GitLab has no remaining open MRs and local `main` matches remote `main` with a clean working tree.
- Zack/team must provide the private Firebase configuration locally and verify Authentication and `users/{uid}` writes against the intended Firebase project before T-14 is marked fully complete.
