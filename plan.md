# Plan

**Owns:** the current task and what comes next.
**Does not own:** required behavior (see [spec.md](./spec.md)); how the app is built (see [design.md](./design.md)).

**Only this file activates work.** A task may be started, by a teammate or an AI assistant, only when it appears under **Active Tasks**.

**Due:** M2 · Update whenever a task starts, finishes, or is blocked.

[Back to INDEX](./INDEX.md)

---

## Current Milestone

**M2**, due **Nov 6, 2026** · Coordinator and Product Owner: see [docs/ROLES.md](./docs/ROLES.md)

**Goal:** Set up Firebase with working accounts, and build a functional, accurate calendar that users can mark and that can be combined across multiple accounts into a shared view (F1). Full sessions and invites are not part of M2.

## Active Tasks

Keep this list short. Each team member should have no more than two active tasks.

| ID | Task | Implements | Owner | Issue / Branch |
|----|------|------------|-------|----------------|
| T-14 | Create the Firebase project and integrate Firebase into the app for account data. Define basic account fields (name, email, password, and so on) and prepare the data model for storing availability data later. | Firebase accounts | Zachary Fitzpatrick | `FirebaseAuth`, !25; integration/build checks recorded in [TESTING.md](./docs/TESTING.md); live Firebase verification remains |
| T-15 | Create the core calendar interface: build the calendar screen skeleton as it will look in the final app, and align it with real-world calendars so years, months, and weekdays display correctly. | UI for calendar | Vincent Zhou | `feature/T-15-calendar-interface`; design plan in [docs/plans/t-15-calendar-interface.md](./docs/plans/t-15-calendar-interface.md) |
| T-16 | Create the calendar day object and an availability data structure. Users can select and deselect days and times; selections persist locally for now, and the saved data can be used to rebuild the calendar's availability. The full calendar is composed of these day objects. | Local availability | Kush Arora | #10; `feature/T-16-day-availability-model` (checkbox 1 implemented, awaiting review). One issue #10 checkbox per MR, starting with the calendar-day model. Arsalan reviews each MR before the next increment. |
| T-17 | Save user availability data to the Firebase backend (coordinate with Zachary Fitzpatrick on T-14). Build a shared calendar or comparison view that highlights times based on availability pulled from multiple Firebase accounts. Only needs to demonstrate building a calendar from multiple accounts' data; full sessions and invites are out of scope. | Firebase availability and shared calendar demo | Arsalan Ahmad | `feature/T-17-firebase-availability` |

## Next

Nothing is queued yet. Add M2 follow-ups here as they come up.

| ID | Task | Implements | Owner |
|----|------|------------|-------|

## Blocked

Nothing is blocked. T-17 depends on T-14 (Firebase setup) and T-16 (availability data structure); coordinate with those owners rather than waiting for them to merge.

| ID | Blocked By | What Is Needed, From Whom |
|----|------------|---------------------------|

## Milestones

| Milestone | Due | Goal | Acceptance Criteria Targeted | Status |
|-----------|-----|------|------------------------------|--------|
| M1 | Oct 23, 2026 | Project skeleton that builds; UI for all main screens with navigation and mock data; M1 docs and icon done; dummy backend. Demo: show the UI and navigate the pages. | None implemented (UI only, for AC-01, AC-02, AC-04 to AC-09) | [x] |
| M2 | Nov 6, 2026 | Firebase set up; accounts working; a functional, accurate markable shared calendar (F1); design.md complete. Demo: walk through the user stories end to end. | AC-01 to AC-04, AC-09, AC-10 | [ ] |
| M3 | Nov 20, 2026 | All must-have features working end to end: sessions, invites, join, persistence, live sync (F2 to F4). Personal calendar integration if time allows (F5). First round of heavy testing. Checkpoint 2 – Orbit. | AC-05 to AC-08, AC-11, AC-12 (+ AC-17 if time) | [ ] |
| M4 | Dec 4, 2026 | Should-have features: recommended times (F6), privacy, final-time alerts, accessibility pass, bug fixes and polish. | AC-13 to AC-16 | [ ] |
| Final | Dec 4, 2026 | Polished, fully usable app and showcase demo (Checkpoint 3 – Landing). | All must-have and should-have | [ ] |

## Done

Move tasks here when they are merged. Record AI assistance for each task as required by the CS407 Use of Generative AI Policy; cite AI-assisted code in the code itself using the policy's required format.

| ID | Task | Completed | Merge Request | AI Assistance |
|----|------|-----------|---------------|---------------|
| T-18 | Fix duplicate Xcode build outputs and save the Xcode project format changes | Oct 30, 2026 | !22; format follow-up on `fix/T-18-xcode-project-format` | Codex (GPT-6); see [build repair](./docs/ai-assistance/2026-10-30-kush-arora-xcode-build-fix.md) and [project synchronization](./docs/ai-assistance/2026-10-30-kush-arora-xcode-project-sync.md) |
| T-01 | Create the initial Xcode project in `code/`, with `.gitignore` and the README's Setup and Checks sections | Oct 24, 2026 | Xcode project: `feature/T-08-scheduling-ui` (Kush Arora). `.gitignore` and README sections: `chore/code-scaffolding` and `docs/readme-design` (Vincent Zhou), Oct 23 | Xcode project: none recorded. `.gitignore` and README sections: Claude Code (Claude Opus 5.5), see [Vincent's log entry](./docs/ai-assistance/2026-10-23-vincent-zhou-design-and-scaffolding.md) |
| T-02 | Write docs/ROLES.md | Oct 23, 2026 | `ksarora-main-patch-15d8` | None recorded |
| T-03 | Write docs/CONVENTIONS.md; team Discord | Oct 24, 2026 | `docs/T-03-conventions` | Claude Code (Claude Opus 5.5) filled in the Team Communication and Code Style sections from Arsalan Ahmad's instructions |
| T-04 | Fill out README.md | Oct 23, 2026 | `docs/readme-design` | Claude Code (Claude Opus 5.5) wrote the README sections at Vincent Zhou's direction; see [Vincent's log entry](./docs/ai-assistance/2026-10-23-vincent-zhou-design-and-scaffolding.md) |
| T-05 | Create the app icon | Oct 28, 2026 | `zrfitzpatric-main-patch-48690` | None recorded |
| T-06 | Draft spec.md | Oct 12, 2026 | `docs/T-06-spec` | Claude Code (Claude Opus 5.5) drafted spec.md from the Week 5 DR and the team's task message; reviewed and edited by Vincent Zhou |
| T-07 | Fill out plan.md | Oct 12, 2026 | `docs/T-07-plan` | Claude Code (Claude Opus 5.5) drafted plan.md from the Week 5 DR and the team's task message; reviewed and edited by Vincent Zhou |
| T-08 | Login screen UI, mock sign-in only | Oct 24, 2026 | `feature/T-08-scheduling-ui` | None recorded |
| T-09 | Home screen UI | Oct 24, 2026 | `feature/T-08-scheduling-ui` | None recorded |
| T-10 | Start Session screen UI | Oct 24, 2026 | `feature/T-08-scheduling-ui` | None recorded |
| T-11 | Join Session screen UI | Oct 24, 2026 | `feature/T-08-scheduling-ui` | None recorded |
| T-12 | Navigation between all screens | Oct 24, 2026 | `feature/T-08-scheduling-ui` | None recorded |
| T-13 | Draft the data model and record the Firebase choice in design.md | Oct 23, 2026 | `docs/readme-design` | Claude Code (Claude Opus 5.5) drafted design.md at Vincent Zhou's direction; see [Vincent's log entry](./docs/ai-assistance/2026-10-23-vincent-zhou-design-and-scaffolding.md) |
