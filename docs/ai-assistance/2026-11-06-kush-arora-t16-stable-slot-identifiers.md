# T-16: Keep calendar slot identifiers stable

| Field | Detail |
|-------|--------|
| Date | 2026-11-06 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-16, issue #10 checkbox 7 |
| Branches and MRs | `feature/T-16-stable-slot-identifiers`; separate open MR, reviewer Arsalan Ahmad; dependency: !37 |

## What the Assistant Did

- Normalize injected grids to valid sorted unique start minutes, preventing duplicate row identities. Regression tests verify selection identity survives input reordering, date navigation, and display time-zone changes without using array positions.
- Updated the relevant design, implementation or regression tests, and verification records on this branch.
- Preserved the main checkout's unrelated project and string-catalog edits.

## What the Student Did

- Requested separate MRs for every remaining checkbox, prepared overnight for Arsalan to review and merge.
- Did not manually edit or verify this increment during this session.

## Verification

- Production app-logic tests passed on macOS: 26 tests (including the existing Compare tests).
- Changed Swift files pass format lint; git diff passes whitespace checks.
- Full combined-stack simulator build is checked separately before handoff; this entry records the tests at this increment.
- Live Firebase, manual UI taps, force-quit/relaunch on a device, and Windows were not verified at this increment.

## Follow-Ups

- Review in checkbox order. Merge !37 to main first, then retarget this MR to main if it still targets its dependency branch. Preserve merge commits for the stack.
- Issue #10 remains open until all increments are reviewed and merged.
