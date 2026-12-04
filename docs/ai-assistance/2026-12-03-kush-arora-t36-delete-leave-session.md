# Delete or leave a session

| Field | Detail |
|-------|--------|
| Date | 2026-12-03 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-36, AC-21 |
| Branches and MRs | `feature/T-36-delete-leave-session`, MR requested |

## What the Assistant Did

- Added T-36 to the active plan, documented the behavior, and implemented the session menu and confirmation.
- Added role-checked Firestore transactions, matching security rules, and fake-service behavior.
- Tested removal, availability cleanup, join-code invalidation, and full-session deletion.

## What the Student Did

- Requested host deletion and participant leave, with simple code and a merge request for review.

## Verification

- Passed 161 iOS unit tests on the iPhone simulator and 81 Firestore rules tests in the local emulator.
- Live Firestore deployment and the two-device UI flow were not verified.

## Follow-Ups

- Review and merge the changes, deploy the updated rules, and run the manual procedure in `docs/TESTING.md`.
