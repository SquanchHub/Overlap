# Firestore session service

| Field | Detail |
|-------|--------|
| Date | 2026-11-18 |
| Student | Kush Siddarth Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-20 / #14 checklist item 2 |
| Branches and MRs | `feature/T-20-firestore-sessions`, draft MR !49; MR !47 merged into main during implementation; review pending |

## What the Assistant Did

- Added `FirestoreSessionService` with atomic session/code creation, bounded collision retries, normalized code lookup, self-only joining, account-scoped list/detail streams, and host final-time writes.
- Added record validation and listener cleanup on cancellation and account changes. A missing cached document does not prematurely terminate a server listener.
- Added the path monitor and live AppServices factory; app startup now explicitly injects live or fake services. Existing Calendar storage remains unchanged.
- Updated design.md and the portable package exclusions for Firebase/Network dependencies.

## What the Student Did

- Authorized separate review increments for the active session service task.
- Completed local Google sign-in. Student review, live acceptance checks, and teammate approval remain pending.

## Verification

- iOS simulator Debug build passed against Firebase SDK 11.15.0.
- All 60 portable app-logic tests passed; these test fakes and Calendar logic, not the Firebase SDK adapter.
- Strict formatting of changed Swift files and `git diff --check` passed.
- Firebase project access and read-only rules inspection succeeded. The deployed release differs from reviewed main and was last updated November 8; no deployment was performed.
- All 40 existing Firestore rules tests passed in the demo-overlap emulator with Node 24 and Firebase CLI 14.12.0. Live SDK create/join, two-device behavior, and manual UI acceptance checks are not verified in this increment.

## Follow-Ups

- Integrated current main (`bfad08e`) after MR !47 merged; MR !49 now targets main.
- Connect Start/Join screens, invite routing, and native tests in their separate checklist increments.
- T-19/T-23 must deploy the reviewed rules before live sessions can work.
- The adapter maps a permission-denied join update to capacity after a valid code lookup, as permitted by the reviewed rules. Unexpected denials require checking rule deployment.
