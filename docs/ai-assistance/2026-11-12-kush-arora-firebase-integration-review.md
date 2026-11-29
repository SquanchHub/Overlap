# Firebase integration review

| Field | Detail |
|-------|--------|
| Date | 2026-11-12 |
| Student | Kush Arora |
| Assistant | OpenAI Codex (GPT-6) |
| Tasks | T-19 live verification; T-21 Calendar recovery; T-20/T-22 session/Friends gap review only |
| Branches and MRs | `fix/T-21-calendar-firebase-recovery`; pushed; [draft MR !44](https://git.doit.wisc.edu/cdis/cs/courses/cs407/fa2026/teams/T_10/T_10-project/-/merge_requests/44), open for teammate review; not approved or merged |

## What the Assistant Did

- Read the active plan, design, authentication and availability services, session store, Friends
  screen, and Firestore rules/tests. Fetched GitLab references and verified local main matched
  origin/main before creating the review branch.
- Identified that Calendar uses Firestore while session creation/joining and Friends still use
  local session data. Asked whether to expand into implementing the existing screens' Firebase
  integration. Kush subsequently limited fixes to Calendar/Firebase and requested only a report
  of session/Friends gaps.
- Ran temporary REST probes against the configured project using disposable accounts and their
  own documents. Checked Authentication, profile isolation, calendar writes/reads/partial updates,
  comparison permissions, and unused-code lookup. Removed all probe accounts and documents.
- Installed test tooling only in a temporary directory and ran the repository's unchanged rules
  tests against the demo Firestore emulator. Did not deploy rules or modify existing user data.
- Reproduced the original ListenerBox keeping a registration supplied after cancellation. Changed
  cleanup to be terminal, idempotent, safe on reentry, and independent of the SDK for testing.
- Added `CalendarSyncState` and regression tests for per-day failures, stale write completions,
  cached snapshots, and retrying explicit clears. Updated the Firestore Calendar store to use
  this state, replay pending edits, and reject callbacks from a replaced listener.
- Added a localized Calendar **Try again** button and a retryable-store protocol. Updated the
  existing portable test package rather than adding Xcode test targets in this limited scope.
- Updated design.md before implementing recovery, recorded the T-21 follow-up in plan.md, and
  documented verified results and open deployment work in `docs/TESTING.md`.

## What the Student Did

- Asked to verify Firebase behavior, including Calendar and Friends.
- Previously supplied the Firebase plist used by the local app configuration.
- Chose Calendar/Firebase fixes only, leaving session and Friends integration for its planned work.
- No manual UI test, code review, or merge by the student is claimed for this session.

## Verification

- 70 OverlapCore tests and 38 app-logic tests passed on macOS.
- After recovery fixes, all 51 app-logic tests passed, including 13 new recovery/lifecycle tests.
- Changed Swift files passed strict format lint; JSON validation and `git diff --check` passed.
- The final 70-test Core run and final simulator build passed. Recursive format lint ran and
  reported 873 existing formatting warnings, beginning in unchanged M1 UI/model files; unrelated
  formatting was not changed.
- 12 checked-in Firestore rule tests passed in the local emulator.
- The iOS simulator build passed, with an existing source Info.plist resource warning.
- Live REST Authentication, profile-owner access, calendar storage/partial updates, and write
  isolation checks passed. Shared availability reads and availability queries failed with HTTP
  403. Unused session-code lookup returned HTTP 404, differing from checked-in M2 rules.
- All temporary-account and temporary-document cleanup requests succeeded.
- Firebase SDK live listeners, UI interaction, offline/relaunch, actual multi-device sessions,
  calendar import, and notifications were not verified. Live rules were not inspected directly
  because no Firebase administrator session was available locally.

## Follow-Ups

- Inspect the live rules before preparing a deployment; do not replace an unknown ruleset with
  the older M2 rules just to make the comparison test pass.
- Complete the active M3 session integration and decide whether Friends should become a view of
  actual shared sessions, replacing the mock behavior currently specified in design.md §4.9.
- Preserve the pre-existing uncommitted Xcode project and string-catalog changes. The ignored
  Firebase plist must remain outside commits.
