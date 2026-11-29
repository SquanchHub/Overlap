# Calendar saved notice

| Field | Detail |
|-------|--------|
| Date | 2026-11-19 |
| Student | Kush Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-21 Calendar/Firebase consistency follow-up |
| Branches and MRs | `fix/T-21-calendar-save-message`; open MR targeting main |

## What the Assistant Did

- Corrected the English `calendar.sync.saved` value to "Saved to your account." The previous notice promised comparison with other accounts even though deployed root Calendar records are private.
- Updated design.md to distinguish private Calendar marks from shared session availability. No access rules or sharing behavior changed.

## What the Student Did

- Requested syncing main and testing the entire app against Firebase, fixing reproducible inconsistencies in separate MRs.

## Verification

- Parsed the changed string catalog as JSON and checked the exact saved value.
- Verified the published rules match main and live backend privacy checks pass; another account cannot read private Calendar marks.
- Whitespace checks pass. This text-only correction does not claim a new simulator or accessibility verification.

## Follow-Ups

- Teammate review and merge. Personal Calendar Compare still requires an agreed sharing model; shared session grids already use a separate permitted collection.
