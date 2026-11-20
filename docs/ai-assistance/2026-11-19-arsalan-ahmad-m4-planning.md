# M4 Work Items

| Field | Detail |
|-------|--------|
| Date | 2026-11-19 |
| Student | Arsalan Ahmad |
| Assistant | Claude (Claude Opus 5.5), working in Arsalan's local clone |
| Tasks | M3 status in plan.md (T-21, T-24 done) and planning for M4 (T-25a to T-32); no task code |
| Branches and MRs | `docs/plan-m4`, local only when this entry was written |

## What the Assistant Did

- Read the M4 row in plan.md, spec.md's should-have criteria (AC-13 to AC-17) and quality requirements, design.md §2.2 and §4.5, the Known Issues in docs/TESTING.md, and the M4 description in the team's Wireframes and Milestones document, then proposed M4 work items.
- Researched direct Google Calendar and Outlook connections (Google Calendar API scopes and Testing-mode limits, Microsoft Graph `calendarView` permissions) and App Store submission requirements (Xcode 26 SDK minimum, in-app account deletion, login services, privacy manifests), and checked the project for an app icon, privacy manifest, usage descriptions, and account deletion.
- Replaced the four placeholder rows under Next in plan.md with T-25a, T-25b, T-25c, and T-26 to T-32. T-28's scope changed from a combined privacy and accessibility pass to the Friends and Compare decision; accessibility moved to T-29.
- Updated the design.md decision on which calendars can be imported.
- Checked the status of each M3 task against `main` (merge commits, the T-24 MRs, `.gitlab-ci.yml`, and the live AC-01/AC-02 row in TESTING.md). Moved T-21 and T-24 to Done, with their merge requests and AI entries. Kept T-19, T-22, and T-23 under Active Tasks, and replaced the long notes under Active Tasks with a short M3 status listing what each still needs; the removed history is in the Done rows and TESTING.md.
- Carried the T-21 close-out from `docs/T-21-done` into this branch, because that branch conflicted with `main`.
- Drafted a CSV file for importing the items as GitLab issues. It is not committed.

## What the Student Did

- Asked for the M4 work items, added direct Google and Outlook connections, and asked for an App Store readiness item.
- Assigned T-32 to Kush Arora. Other owners are left for the team to agree.
- Asked for plan.md to show the M3 work that's done and the new M4 items.
- Creates the branch, and commits, pushes, opens the merge request, and imports the issues.

## Verification

- `git diff --check` printed no problems. No code changed, so no tests were run.
- T-24 was marked done because both remaining MRs (!66, !67) are merged; Kush Arora should confirm. T-19, T-22, and T-23 were not marked done: TESTING.md still lists the live AC-01/AC-02 check as not run, T-22's two-device and force-quit checks are open, and `main` has no CI file.
- App Store and API requirements were checked against Apple, Google, and Microsoft documentation on Nov 19, 2026; they can change before submission.

## Follow-Ups

- Agree on owners for T-25a to T-31 and the notification option for T-27.
- Move each item to Active Tasks when its owner starts it.
