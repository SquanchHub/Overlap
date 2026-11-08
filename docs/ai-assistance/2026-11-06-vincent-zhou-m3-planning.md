# Firebase Check and M3 Planning

| Field | Detail |
|-------|--------|
| Date | 2026-11-06 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5), in the VS Code extension |
| Tasks | none (plan.md upkeep as M3 Coordinator); defines and activates T-19 to T-24 |
| Branches and MRs | `docs/plan-m3-active` (this entry; pushed, merge request to be opened) |

## What the Assistant Did

- **Firebase check (no repository changes):** built and ran the app on the iPhone 18 Pro simulator. Found that Firebase never started because `code/Overlap/GoogleService-Info.plist` was missing, so sign-in returned the "unavailable" error. After Vincent added the file, rebuilt and confirmed that Firebase starts with project `overlap-b7f52`, and that email sign-in is enabled (a sign-in request for a made-up email returned `INVALID_LOGIN_CREDENTIALS`; no account was created).
- **Findings carried into the plan:** `.firebaserc` names only `demo-overlap`, so the rules may never have been deployed to the real project (now in T-19 and T-23). The Xcode project has no test targets, so `xcodebuild test` fails (now T-24). `npm install` in `code/firebase` crashes on Node 20 and works on Node 22, while the project asks for Node 24 (now in T-23).
- **plan.md:** moved T-14 to T-17 to Done with their branches and AI-assistance links, and marked M2 complete. Switched the Current Milestone to M3. Added Active Tasks T-19 to T-24 (sessions, start and join, session availability, Session screen and Home, CI/CD, test targets), with an order of work, a Mac and Windows split, queued tasks T-25 to T-28, and blockers.
- **design.md:** updated the §4.2 deploy note; recorded the proposed M3 decision for the Calendar tab in §4.8; added §4.9 (which task replaces each piece of the M1 mock sessions) and §5.6 (the CI/CD pipeline); updated the `.firebaserc` and lockfile lines in §5.1; added four rows to §6.
- **GitLab issues:** generated pre-filled new-issue links (title, checklist, `/assign`, `/due`) for T-19 to T-24. The first links were about 4,000 characters, and GitLab showed "Waiting for GitLab to boot" when Vincent opened them. The assistant regenerated shorter links (750 to 930 characters) that point to plan.md and design.md for details. Then, for the course's M3 planning worksheet, added user story IDs next to the acceptance criteria in plan.md and in the links, and set T-23 and T-24 to target Nov 13. The issues themselves were not created.

## What the Student Did

- Asked for the app to be run and Firebase problems found, and supplied the private `GoogleService-Info.plist` (not committed).
- Asked for a planning branch, the M3 tasks, plan.md and design.md updates, pre-filled GitLab issue links for each person's task, and a CI/CD task.

## Verification

- `OverlapCore`: 70 tests passed on macOS. Firestore rules: 12 tests passed on the emulator with Node 22. The Debug simulator build succeeded, with and without the plist.
- **Not verified:** that the rules are deployed to `overlap-b7f52` (the Firebase CLI isn't logged in on this Mac); a real sign-in or Firestore write from the app; the app's unit and UI tests (no test targets exist).
- **Assumptions to check:** task owners were chosen from earlier work and from which teammates appear to work without a Mac (Arsalan Ahmad's T-17 entry reports Linux runs). GitLab usernames in the links are assumed to be the wisc NetIDs (`zrfitzpatric`, `ksarora`, `ahmad34`, `vzhou2`).

## Follow-Ups

- The team confirms or changes the owners in plan.md, then creates the six issues and fills in the Issue column.
- Team decisions marked **(proposed)** in design.md §4.8, §4.9, and §6.
- `code/firebase/package-lock.json` (generated with Node 22) is untracked and is not part of this branch; T-23 commits one generated with Node 24.
