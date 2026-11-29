# Merged app and live Firebase verification

| Field | Detail |
|-------|--------|
| Date | 2026-11-19 |
| Student | Kush Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-24 verification follow-up; active M3 integration checks |
| Branches and MRs | `fix/T-24-app-verification`; open MR targeting main. Calendar notice correction is separate MR !68. |

## What the Assistant Did

- Fast-forwarded the original main checkout to merged !66/!67 (`f27c38c`), then `33d1937` after teammates merged CI/M4 planning. Preserved its two pre-existing unstaged Xcode project/string-catalog edits. Used a separate worktree for verification.
- Resolved the MR !70 planning conflict by retaining the new M4 plan/completed-task ownership and adding this verification follow-up, current live evidence and accurate CI status. The intervening main changes did not alter app/test/Core/rules source, so passing runtime results still apply.
- Reauthenticated Firebase CLI as ksarora@wisc.edu, verified administrator cleanup permissions, and read the published Firestore rules back to confirm they exactly match main. No rules deployment occurred.
- Added an explicit opt-in production-backend UI test covering temporary accounts, share-sheet Copy, Start/Join, confirmed counts, sign-in rejection, Home/Sessions navigation, the current Friends empty state, Calendar and session relaunch persistence.
- Expanded the existing opt-in native Firebase check to exercise Calendar day merge/clear, offline Calendar and session queues, server acknowledgements and combined counts.
- Ran the standard native, portable, Core and emulator suites; ran two-client live Firebase contract probes with administrative cleanup verification.
- Updated design.md, plan.md and docs/TESTING.md with evidence and known limits. Private verification schemes and Firebase configuration remain ignored; temporary test artifacts stay outside the repository.

## What the Student Did

- Confirmed teammates merged the earlier MRs, requested an up-to-date main checkout and full-app/Firebase testing before their own Xcode testing.
- Authorized Firebase sign-in; Google browser authentication completed for the same account.
- Retained the workflow of separate commits/MRs for teammate review and merging.

## Verification

- Default native run: 112 unit tests and six UI tests passed, zero failures; two opt-in live tests skipped.
- Portable app: 112 passed. Core: 112 passed. Firestore emulator: 56 passed.
- Fourteen live backend checks passed, including another client's availability/count update within five seconds. Both JavaScript probe attempts removed their temporary accounts and documents; absence was verified.
- Expanded native Firebase check passed. The first live UI attempt assumed a Close button on the system share sheet; failure artifacts showed ActivityListView with Copy instead. Corrected the test to use Copy. Three accounts and ten created documents from that interrupted attempt were removed and verified absent before rerunning.
- Corrected live UI test passed with zero failures, including both accounts, session/Calendar relaunch, bad-password rejection and sign-out. Administrator reads confirmed the UI data on the server. The final two accounts and seven documents were removed and verified absent; details are in docs/TESTING.md.
- Changed Swift files pass strict format lint. Recursive format output still contains pre-existing diagnostics in unchanged production files (650 lines).
- Physical-device testing, two simultaneous device UIs, airplane-mode app relaunch, VoiceOver, largest-text layouts and GitLab macOS runner execution were not verified.

## Follow-Ups

- Teammate review/merge of this verification MR and the separate Calendar message MR.
- Friends remains an empty-state screen; private Calendar Compare is still denied by design. Import, recommendations, final-time/notification UI and actual reminders are later tasks; this session does not claim they are implemented.
