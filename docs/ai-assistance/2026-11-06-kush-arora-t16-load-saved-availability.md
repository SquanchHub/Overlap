# T-16: Restore saved calendar selections

| Field | Detail |
|-------|--------|
| Date | 2026-11-06 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-16, issue #10 checkbox 6 |
| Branches and MRs | `feature/T-16-load-saved-availability`; separate open MR, reviewer Arsalan Ahmad; dependency: !36 |

## What the Assistant Did

- Connect the non-Firebase calendar to its account-scoped local store. Real-file view-model tests restore rows, badges, and bulk state in a fresh instance, preserve other saved dates after the first edit, and verify account switching isolation.
- Updated the relevant design, implementation or regression tests, and verification records on this branch.
- Preserved the main checkout's unrelated project and string-catalog edits.

## What the Student Did

- Requested separate MRs for every remaining checkbox, prepared overnight for Arsalan to review and merge.
- Did not manually edit or verify this increment during this session.

## Verification

- Production app-logic tests passed on macOS: 23 tests (including the existing Compare tests).
- Changed Swift files pass format lint; git diff passes whitespace checks.
- Full combined-stack simulator build is checked separately before handoff; this entry records the tests at this increment.
- Live Firebase, manual UI taps, force-quit/relaunch on a device, and Windows were not verified at this increment.

## Follow-Ups

- Review in checkbox order. Merge !36 to main first, then retarget this MR to main if it still targets its dependency branch. Preserve merge commits for the stack.
- Issue #10 remains open until all increments are reviewed and merged.
