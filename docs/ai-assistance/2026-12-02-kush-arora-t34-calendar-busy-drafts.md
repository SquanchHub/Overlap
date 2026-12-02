# Calendar busy marks and session drafts

| Field | Detail |
|-------|--------|
| Date | 2026-12-02 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-34 |
| Branches and MRs | `feature/T-34-calendar-busy-drafts`, local only |

## What the Assistant Did

- Added the task to the active plan and documented the Calendar semantics before implementation.
- Added separate Busy and Free modes, an owner-only busy store, and an editable host draft prefilled on session creation.
- Added regression checks for draft prefill, privacy, and legacy free marks.

## What the Student Did

- Defined the calendar-to-session behavior and delegated the treatment of existing calendar marks.

## Verification

- Ran the iOS unit suite and Firestore emulator rules suite.
- Live Firebase sync, signed-device UI, and deployment were not verified.

## Follow-Ups

- Review the branch and verify on a device using the updated rules in a test project.
