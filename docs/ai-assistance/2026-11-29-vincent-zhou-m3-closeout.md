# M3 Close-out and M4 Plan

| Field | Detail |
|-------|--------|
| Date | 2026-11-29 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5) |
| Tasks | none (plan.md upkeep as M3 Coordinator); closes T-19, T-22, T-23, T-24 follow-up, T-27 and the T-32 icon fix; lists every assigned M4 task (T-25a, T-28 to T-32) as active; defines stretch task T-33 |
| Branches and MRs | `docs/plan-m3-closeout`; MR not yet opened |

## What the Assistant Did

- Pulled `main` (fast-forward to `5a768e4`) and compared plan.md with the merge history since Nov 19.
- **plan.md:** made M4 and Final the current milestone with a Dec 1 feature freeze; moved T-19, T-22, T-23 (starter pipeline), the T-24 follow-up, T-27 (basic flow) and the T-32 icon fix to Done with their MR numbers and AI-assistance links; ticked M3; added an M3 close-out section listing what carries forward; moved the T-22 two-device and fully offline checks into T-30; filled in owners and issue numbers (#19 to #28) for the M4 tasks. At the student's request, every assigned task (T-25a, T-28, T-29, T-30, T-31, T-32) is in Active Tasks, and Next holds only the unassigned stretch tasks (T-33, T-25b, T-25c).
- Added **T-33**, a stretch task for final-time notifications (the AC-15 notification part, split off from T-27).
- **design.md:** §4.5 and §6 now say notifications are stretch task T-33, with the option chosen when it starts.
- Drafted the GitLab issue title and description for T-33 (given in chat for the student to create).

## What the Student Did

- Asked for the pull and a next-steps plan, then approved the M3 close-out on a new branch.
- Supplied the M4 issue list and owners from GitLab (Vincent: T-25a, T-29; Zachary: T-28, T-30; Arsalan with Zachary: T-31; Kush: T-27, T-32).
- Asked for every assigned task to be listed as active and only unassigned tasks to stay in Next.
- Decided notifications are a stretch goal, and noted that Kush Arora has a paid Apple Developer account.

## Verification

- Documentation only; no code changed and no tests were run.
- Owners and issue numbers come from a screenshot of the GitLab issue list; the T-33 issue number isn't known yet.
- The T-23 GitLab runner status was not checked.

## Follow-Ups

- Create the T-33 issue and put its number in plan.md.
- Zachary Fitzpatrick has T-28 and T-30 active and helps on T-31; the team should confirm that load.
- The untracked `docs/plans/m4-and-app-store.md` draft and its INDEX line use task numbers that conflict with plan.md; they were left out of this branch.
