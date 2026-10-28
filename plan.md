# Plan

**Owns:** the current task and what comes next.
**Does not own:** required behavior (see [spec.md](./spec.md)); how the app is built (see [design.md](./design.md)).

**Only this file activates work.** A task may be started, by a teammate or an AI assistant, only when it appears under **Active Tasks**.

**Due:** M1 · Update whenever a task starts, finishes, or is blocked.

[Back to INDEX](./INDEX.md)

---

## Current Milestone

**M1**, due **Oct 23, 2026** (Checkpoint 1 – Takeoff, Oct 30) · Coordinator and Product Owner: see [docs/ROLES.md](./docs/ROLES.md)

**Goal:** Set up an iOS project that builds and has the main screens from the wireframes (Login, Home, Start Session, Join Session), navigable with mock data and no backend. Also complete the M1 documents (README, INDEX, spec, plan, CONVENTIONS, ROLES) and the app icon.

**This week (due Sun, Oct 18):** codebase setup and the documents M1 requires. **Next week:** building the UI screens and navigation.

## Active Tasks

Keep this list short. Each team member should have no more than two active tasks.

| ID | Task | Implements | Owner | Issue / Branch |
|----|------|------------|-------|----------------|
| T-01 | Create the initial Swift/SwiftUI Xcode project in `code/`, with a Swift/Xcode `.gitignore`, ready for UI work. Document all setup steps (Xcode version, iOS target, how to run) in the README's Setup and Checks sections. | Setup | Kush Arora | `feature/T-01-xcode-project` |
| T-02 | Write [docs/ROLES.md](./docs/ROLES.md) from the DR milestone roles, and read spec.md and plan.md to catch up on last week's planning. | — | Arsalan Ahmad | `docs/T-02-roles` |
| T-03 | Write [docs/CONVENTIONS.md](./docs/CONVENTIONS.md) (Swift code style, naming, communication). Create the team Discord and schedule the next team meeting for Sun Oct 18 or Mon Oct 19. | — | Arsalan Ahmad | `docs/T-03-conventions` |


## Next

Planned for the week of Oct 19 (M1, week 2). The Product Owner will assign them; the proposed owner is whoever sketched that screen in the DR.

| ID | Task | Implements | Owner |
|----|------|------------|-------|
| T-08 | Login screen UI, mock sign-in only | UI for AC-01, AC-02 | Kush Arora (proposed) |
| T-09 | Home screen UI: Start Session and Join Session buttons, plus an Upcoming Events list with mock data and an empty state | UI for AC-04 | Vincent Zhou (proposed) |
| T-10 | Start Session screen UI: session code, time grid, and Send Invite (share sheet) | UI for AC-05, AC-06 | Zachary Fitzpatrick (proposed) |
| T-11 | Join Session screen UI: code entry, availability grid, and Confirm | UI for AC-07, AC-08, AC-09 | Arsalan Ahmad (proposed) |
| T-12 | Navigation between all screens: Login → Home → Start Session / Join Session → back | M1 demo | Unassigned |
| T-13 | Draft the data model (users, sessions, availability) and record the Firebase choice in [design.md](./design.md) | M1 baseline | Unassigned |
| T-14 | Create Firebase project and integrate Firebase into the app for account data. Define basic account fields (name, email, password, etc.) and prepare the data model for storing availability data later | M1 baseline | Zachary Fitzpatrick |
| T-15 | Create the core calendar interface: build the calendar screen skeleton, align dates with real-world calendars, and correctly display years, months, and weekdays | UI for calendar | Vincent Zhou |
| T-16 | Create the calendar day object and availability data structure. Allow users to select/deselect days and times, persist selections locally, and support reconstructing calendar availability from saved data | Local availability functionality | Kush Arora |
| T-17 | Save user availability data to the Firebase backend, coordinating with Zachary Fitzpatrick as needed. Implement a shared calendar/comparison view that combines availability data from multiple Firebase accounts and highlights overlapping availability. Demonstrate functionality with multiple accounts; full sessions and invitations are out of scope | Firebase availability and shared calendar demo | Arsalan Ahmad |


## Blocked

| ID | Blocked By | What Is Needed, From Whom |
|----|------------|---------------------------|
| T-08 to T-12 | T-01 | The Xcode project must be merged into `main` first (Kush Arora). |

## Milestones

| Milestone | Due | Goal | Acceptance Criteria Targeted | Status |
|-----------|-----|------|------------------------------|--------|
| M1 | Oct 23, 2026 | Project skeleton that builds; UI for all main screens with navigation and mock data; M1 docs and icon done; dummy backend. Demo: show the UI and navigate the pages. | None implemented (UI only, for AC-01, AC-02, AC-04 to AC-09) | [ ] |
| M2 | Nov 6, 2026 | Firebase set up; accounts working; a functional, accurate markable shared calendar (F1); design.md complete. Demo: walk through the user stories end to end. | AC-01 to AC-04, AC-09, AC-10 | [ ] |
| M3 | Nov 20, 2026 | All must-have features working end to end: sessions, invites, join, persistence, live sync (F2 to F4). Personal calendar integration if time allows (F5). First round of heavy testing. Checkpoint 2 – Orbit. | AC-05 to AC-08, AC-11, AC-12 (+ AC-17 if time) | [ ] |
| M4 | Dec 4, 2026 | Should-have features: recommended times (F6), privacy, final-time alerts, accessibility pass, bug fixes and polish. | AC-13 to AC-16 | [ ] |
| Final | Dec 4, 2026 | Polished, fully usable app and showcase demo (Checkpoint 3 – Landing). | All must-have and should-have | [ ] |

## Done

Move tasks here when they are merged. Record AI assistance for each task as required by the CS407 Use of Generative AI Policy; cite AI-assisted code in the code itself using the policy's required format.

| ID | Task | Completed | Merge Request | AI Assistance |
|----|------|-----------|---------------|---------------|
| T-06 | Draft spec.md | Oct 12, 2026 | `docs/T-06-spec` | Claude Code (Claude Opus 5.5) drafted spec.md from the Week 5 DR and the team's task message; reviewed and edited by Vincent Zhou |
| T-07 | Fill out plan.md | Oct 12, 2026 | `docs/T-07-plan` | Claude Code (Claude Opus 5.5) drafted plan.md from the Week 5 DR and the team's task message; reviewed and edited by Vincent Zhou |
Zachary Fitzpatrick | `docs/T-04-readme` |
| T-05 | Create the app icon in [docs/assets/icon/](./docs/assets/icon/): a 1024 × 1024 iOS icon that fits the name *Overlap*, plus the 512 × 512 `icon.png`. | — | Zachary Fitzpatrick | `feature/T-05-app-icon` |
| T-04 | Fill out [README.md](./README.md): project description, team table, and repository layout. Remove the template note. | Zachary Fitzpatrick | 
