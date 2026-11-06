# T-16: Add availability import and export

| Field | Detail |
|-------|--------|
| Date | 2026-11-06 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-16, issue #10 checkbox 9 |
| Branches and MRs | `feature/T-16-availability-transfer`; separate open MR, reviewer Arsalan Ahmad; dependency: !39 |

## What the Assistant Did

- Make UserAvailability Codable with normalized date and minute maps and SDK-independent document fields. Add explicit local export and account-checked atomic replacement, preserving saved time zones and restoring memory on a failed import. Verify JSON, document-parser, account-isolation, and real-file transfer behavior.
- Updated the relevant design, implementation or regression tests, and verification records on this branch.
- Preserved the main checkout's unrelated project and string-catalog edits.

## What the Student Did

- Requested separate MRs for every remaining checkbox, prepared overnight for Arsalan to review and merge.
- Did not manually edit or verify this increment during this session.

## Verification

- Production app-logic tests passed on macOS: 33 tests (including the existing Compare tests). The separate Core suite also passed (70 tests).
- Changed Swift files pass format lint; git diff passes whitespace checks.
- Full combined-stack simulator build is checked separately before handoff; this entry records the tests at this increment.
- Live Firebase, manual UI taps, force-quit/relaunch on a device, and Windows were not verified at this increment.

## Follow-Ups

- Review in checkbox order. Merge !39 to main first, then retarget this MR to main if it still targets its dependency branch. Preserve merge commits for the stack.
- Issue #10 remains open until all increments are reviewed and merged.
