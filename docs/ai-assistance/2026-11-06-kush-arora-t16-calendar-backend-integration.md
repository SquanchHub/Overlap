# T-16: Connect saved availability to calendar comparison

| Field | Detail |
|-------|--------|
| Date | 2026-11-06 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-16, issue #10 checkbox 10 |
| Branches and MRs | `feature/T-16-calendar-backend-integration`; separate open MR, reviewer Arsalan Ahmad; dependency: !40 |

## What the Assistant Did

- Add shared day-model adapters to DayMarksStore, use them for calendar edits, normalize Firestore day patches, and load the current local account into comparison through a lazy directory. Integration tests exercise real local files, backend document parsing, comparison totals, fresh subscriptions, account identity, and load errors.
- Updated the relevant design, implementation or regression tests, and verification records on this branch.
- Preserved the main checkout's unrelated project and string-catalog edits.

## What the Student Did

- Requested separate MRs for every remaining checkbox, prepared overnight for Arsalan to review and merge.
- Did not manually edit or verify this increment during this session.

## Verification

- Production app-logic tests passed on macOS: 38 tests (including the existing Compare tests). The separate Core suite also passed (70 tests).
- Changed Swift files pass format lint; git diff passes whitespace checks.
- Full combined-stack iOS Simulator Debug build passed with the real Firebase SDK and signing disabled. The existing Info.plist resource warning remains. The original controlled-callback Firestore regression also retained both 9 AM and 10 AM selections; it uses a test double, not a live server.
- Live Firebase, manual UI taps, force-quit/relaunch on a device, and Windows were not verified at this increment.

## Follow-Ups

- Review in checkbox order. Merge !40 to main first, then retarget this MR to main if it still targets its dependency branch. Preserve merge commits for the stack.
- Issue #10 remains open until all increments are reviewed and merged.
