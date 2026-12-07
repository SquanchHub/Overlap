# M4 Records and Checkpoint Slides

| Field | Detail |
|-------|--------|
| Date | 2026-12-06 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5) |
| Tasks | none (record-keeping for T-25a and T-29, and checkpoint deliverables) |
| Branches and MRs | `docs/m4-records-and-slides`; pushed, MR to be opened |

## What the Assistant Did

- Pulled `main` (fast-forward to `a233cba`) and compared plan.md, docs/TESTING.md, and the merge history with Vincent's M3 and M4 work while drafting his individual contributions report (the report itself is not in the repository).
- **plan.md:** the T-25a Done row said "None recorded" for AI assistance; it now links the [T-25a entry](./2026-11-29-vincent-zhou-t25a-calendar-import.md), gives MR !78, and corrects the completed date to Nov 29 (the merge date). It also says the real-device checks for AC-17 and AC-14 are still open, as TESTING.md does.
- **plan.md:** moved T-29 from Active Tasks to Done with MR !80 (merged Dec 2), a link to the [T-29 entry](./2026-11-29-vincent-zhou-t29-accessibility.md), and a note that the VoiceOver walk-through and on-device grayscale check were not run.
- Committed the Checkpoint 2 slides, Checkpoint 3 slides, and Checkpoint 3 poster from Vincent's working copy (`docs/*.pptx`), and listed them in INDEX.md.

## What the Student Did

- Asked for the contribution report and the list of gaps, then approved fixing the plan.md rows and committing the slides on a new branch.

## Verification

- `git diff --staged` checked before committing: only plan.md, the three slide lines in INDEX.md, the three `.pptx` files, and this entry. Vincent's other uncommitted changes (two plan-document lines in INDEX.md, design.md, and `docs/plans/*.md`) were left out.
- MR numbers and dates come from the merge commits (`679637f` for !78, `f1f5424` for !80).
- Not verified: the slide contents were not opened, and who made which slides is not recorded here.

## Follow-Ups

- Run the T-25a device checks (AC-17, AC-14) and the T-29 VoiceOver and Color Filters checks, and record them in TESTING.md.
