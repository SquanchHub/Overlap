# Session service contracts and fakes

| Field | Detail |
|-------|--------|
| Date | 2026-11-18 |
| Student | Kush Siddarth Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-20, issue #14 checklist item 1; T-24 planning |
| Branches and MRs | `feature/T-20-service-contracts`; review pending |

## What the Assistant Did

- Added the session and connectivity protocols, typed session errors, and an injectable `AppServices` container.
- Added shared, thread-safe fake session storage and services with account-scoped streams, membership updates, collision handling, participant limits, and host-only finalization.
- Included the Foundation-only services in the portable test package and added service tests.
- Updated design.md and plan.md to describe the implementation boundaries and separate review increments.
- Started Firebase CLI sign-in and verified access to the configured project without changing remote configuration.

## What the Student Did

- Requested separate commits and merge requests for teammates to review and merge.
- Provided the active T-20 and T-24 issues and completed Google sign-in on this Mac.
- Student code review and acceptance testing remain pending.

## Verification

- `swift test --package-path code`: 60 tests passed, including nine new session-service tests.
- Xcode Debug simulator build passed with Firebase SDK 11.15.0; strict Swift formatting for changed files and `git diff --check` passed.
- Repository-wide formatting was run and reports existing formatting warnings in unchanged files (1,356 diagnostic lines); the changed files pass strict lint.
- No Firestore session adapter, new session UI, or live session writes were implemented or verified in this increment.

## Follow-Ups

- Review and merge this dependency before its subsequent checklist MRs.
- Deployed Firestore rules differ from reviewed main; the remote release was last updated November 8. No deployment was performed.
- Implement Firestore session persistence, Start/Join view models and screens, invite routing, and native test targets in their own increments.
- Existing local Xcode project and string-catalog edits are preserved separately from this commit.
