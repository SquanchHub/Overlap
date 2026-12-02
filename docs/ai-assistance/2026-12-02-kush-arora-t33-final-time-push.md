# Final-time push notifications

| Field | Detail |
|-------|--------|
| Date | 2026-12-02 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-33, notification portion of T-27 (GitLab #23) |
| Branches and MRs | `feature/T-33-final-time-push`, draft GitLab MR !83 |

## What the Assistant Did

- Activated T-33 under GitLab #23 in the plan and updated the notification design.
- Added the iOS permission flow, APNs and Firebase Messaging registration, sign-out cleanup, and device registration rules.
- Added the Cloud Function for final-time changes, tests, and a physical-device verification procedure.
- Resolved merge conflicts with the Calendar, registration, and accessibility updates on main.

## What the Student Did

- Chose FCM push and authorized moving the notification work back into the active plan under the original issue.
- Confirmed that the Google Calendar and Outlook OAuth registrations had not been set up.

## Verification

- Built for the iOS simulator and ran the focused iOS unit and launch tests.
- Ran the Cloud Functions tests on Node 22 and ran the Firestore rules suite against the local emulator.
- Production deployment, signed-device registration, and APNs delivery were not verified.

## Follow-Ups

- Confirm Firebase Blaze and APNs configuration, review the code, and verify push delivery with a host and participant device using the procedure in `docs/TESTING.md`.
- Start T-25b and T-25c separately when their prerequisites are ready.
