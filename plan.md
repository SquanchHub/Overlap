# Plan

**Owns:** the current task and what comes next.
**Does not own:** required behavior (see [spec.md](./spec.md)); how the app is built (see [design.md](./design.md)).

**Only this file activates work.** A task may be started, by a teammate or an AI assistant, only when it appears under **Active Tasks**.

**Due:** M3 · Update whenever a task starts, finishes, or is blocked.

[Back to INDEX](./INDEX.md)

---

## Current Milestone

**M3**, due **Nov 20, 2026** (Checkpoint 2 – Orbit) · Coordinator: Vincent Zhou · Product Owner: Kush Arora (see [docs/ROLES.md](./docs/ROLES.md))

**Goal:** Every must-have feature works end to end on Firebase: start a session, invite by share sheet or code, join, mark and confirm availability in the session, see live combined counts, and find everything again after a relaunch or on a second device (F2 to F4). Replace the M1 mock sessions that are stored on the phone. Add a CI pipeline so every merge request runs the checks, and record the first round of heavy testing in [TESTING.md](./docs/TESTING.md). Calendar import (F5, AC-17) only if time allows.

**Order of work:** two pieces unblock everyone else and merge first, by **Nov 10**: the session models in `OverlapCore` (T-19, checkbox 1) and the service protocols, `AppServices`, and fake services (T-20, checkbox 1). T-21 and T-22 start right away against the protocol shapes in [design.md §5.4](./design.md#54-service-protocols-app-target) and switch to Firestore as the services land. T-23 (CI) and T-24 (test targets) target **Nov 13**, so the rest of M3 is checked by them. Everything else targets Nov 20. The handover from the M1 mock screens is in [design.md §4.9](./design.md#49-replacing-the-m1-mock-sessions-m3).

**Mac and Windows split:** Core, rules, and CI work (T-19, T-21's logic, T-23) can be done without Xcode. Work in the app target needs a Mac (T-20, T-22, T-24). Every merge request that changes the app target is run on a Mac before merging ([design.md §5.5](./design.md#55-working-on-windows-vs-code)).

## Active Tasks

Keep this list short. Each team member should have no more than two active tasks.

| ID | Task | Implements (user stories: criteria) | Owner | Issue / Branch |
|----|------|------------|-------|----------------|
| T-19 | Session models and session security rules. Add `Session`, `GridSpec`, `SessionCode`, `InviteLink`, and `SessionList` to `OverlapCore`, with the tests in design.md §5.3. Add the `sessions` and `sessionCodes` rules from design.md §4.2, with emulator tests. Deploy the rules to the real Firebase project (`overlap-b7f52`), and record the live AC-01 and AC-02 check that T-14 left open. | US-02, US-07: AC-05, AC-07, AC-08 (models and rules); AC-01, AC-02 (live check) | Zachary Fitzpatrick | Issue: to be created; `feature/T-19-session-models-rules` |
| T-21 | Session availability and live group counts. Add `Availability`, `GroupAvailability`, `HeatLevel`, and `SyncStatus` to `OverlapCore`. Add the `sessions/{id}/availability/{uid}` rules with tests. Build `AvailabilityService` (Firestore and fake), `DraftStore`, and `SessionViewModel` (design.md §3), with ViewModel tests: Confirm saves the draft, and other participants' confirms update the counts live. | US-01, US-05: AC-09, AC-10, AC-11 | Arsalan Ahmad | Issue: to be created. Part 1 (Core types and session availability rules, with tests) merged from `feature/T-21-session-availability`. Part 2 (`AvailabilityService` Firestore and fake, `DraftStore`, `SessionViewModel`, with tests) merged via `a3fda50`; native app tests pass on a Mac, and the native Firebase check verifies shared availability. |
| T-22 | Session screen, Home, and offline. Build the shared Session screen (`SessionView`, grid, day list, cells) on `SessionViewModel`, with **My Times** and **Group** modes, replacing `AvailabilityView` and the mock `BestTimesView`. `HomeViewModel` lists upcoming sessions from Firestore through `SessionList.upcoming`. Turn on Firestore's persistent cache, add `ConnectivityMonitor` and the offline banners, and remove the phone-only session storage from `SessionStore`. Verify AC-03 on two devices and AC-12 after a force-quit. | US-01, US-05, US-07: AC-03, AC-04, AC-09 to AC-12 (screens) | Vincent Zhou | Issue: to be created; `feature/T-22-session-screen-home` |
| T-23 | CI/CD pipeline. Add `.gitlab-ci.yml` with the jobs in design.md §5.6: `OverlapCore` tests and `swift format lint` on Linux, and the Firestore rules tests on the emulator (Node 24, committed `package-lock.json`). Add an iOS simulator build job if a macOS runner is available. Add a manual job on `main` that deploys the Firestore rules to `overlap-b7f52` from a masked CI/CD variable. Point `.firebaserc` at the real project for deploys; tests keep `demo-overlap`. Update the README Checks and the Definition of Done. | All user stories (checks on every merge request) | Zachary Fitzpatrick | Issue: to be created; `chore/T-23-ci-pipeline` |
| T-24 | Make the app tests runnable. Add `OverlapTests` (unit) and `OverlapUITests` (UI) targets to the Xcode project and the Overlap scheme's Test action, so `xcodebuild test` runs. Native targets and the shared scheme are merged. Keep the existing tests passing and finish the UI flows in design.md §5.3 as the M3 screens land. | Supports testing of US-01, US-02, US-05, US-07 (AC-05 to AC-12) | Kush Arora | Issue: #18; `fix/T-24-test-targets` |

Calendar/Firebase verification follow-up (Nov 12, under T-21): repair Calendar listener cleanup,
failed-write status, and retry behavior, merged through MR !44 in `8ebb5e5`.
Review the T-19 follow-up on `fix/T-19-firebase-consistency`
([draft MR !45](https://git.doit.wisc.edu/cdis/cs/courses/cs407/fa2026/teams/T_10/T_10-project/-/merge_requests/45)). Keep the current
session and Friends screens unchanged as requested by Kush. The merged T-19 rules explain the live
availability query failure: root calendars are owner-only while Compare queries the collection.
Preserve this privacy restriction. Under the active T-19 review, restore Calendar document validation,
repair the merged rule tests, and validate the new models against the existing Calendar fixes. See
[the integration review](./docs/TESTING.md#firebase-integration-review-2026-11-12).

T-19 model dependency is resolved by `ba9c9aa` (Nov 12): T-20, T-21, and T-22 can use the merged
Core session models. Rule validation and deployment review do not mark the remaining M3 services complete.

T-20 / #14 increments were submitted separately and are now merged: service contracts/fakes
(!47), Firestore sessions (!49), Start (!51), Join (!54), reviewed routing integration (!57), and
native verification (!62). The routing integration recovers the reviewed !55 work into main.
Main includes these increments and the T-24 native test foundations; T-20 is recorded as done below.

With explicit student approval, reviewed main rules (`db8382b`) were deployed Nov 18 after all
56 emulator tests passed; published source matched exactly. Twelve live backend-contract checks
passed. The subsequent native Swift SDK check passed creation, normalized/idempotent joining,
membership privacy, both users' session lists, and shared availability. All temporary accounts and
documents were removed and verified absent. See docs/TESTING.md for limits and repeat instructions.

T-24 / #18 checkboxes 1–4 are merged: hosted native unit tests (!58), the UI target (!59), the shared
Overlap scheme (!60), and existing-test/resource cleanup (!61). Debug testability and active
architecture are configured; Info.plist is a build input rather than a copied app resource.
The integrated shared scheme passes 112 native app tests with the live Firebase test skipped by default
(113 discovered). Portable app tests pass 112 tests; Core passes 112 tests.

T-24 / #18: !63 (session UI flows) and !64 (native test command handover) are merged.
Vincent's shared Session screen and Firebase Home list are merged in `a4a52e1`, including
his toggle/confirm UI test. The remaining integration work is on
`fix/T-24-portable-integration` (!66) and `fix/T-24-grid-ui-coverage` (based on !66):
repair the portable manifest, verify the integrated suite, and extend the grid test to cover
reopening saved marks and confirming an empty selection. Teammates review and merge these MRs;
!66 and !67 are now merged in `f27c38c`. The six original T-24 checklist increments
are merged; the requested live verification follow-up below remains active. CI configuration
and runner execution remain Zachary's T-23 work.
Two-device UI and offline force-quit acceptance checks remain T-22 verification responsibilities.

T-24 verification follow-up requested by Kush (Nov 19): verify merged main with the
full native fake-service suite and an explicit opt-in live Firebase UI run using disposable
accounts, including authentication, sessions, Calendar persistence and app relaunch. Record
limits and known unimplemented features; keep fixes and evidence in reviewed MRs.
Default native 112 unit + six UI, portable 112, Core 112, emulator 56 and 14 live backend
checks pass. Expanded native offline queues and live production UI/relaunch checks pass; all
temporary data was removed and verified absent. Evidence is in docs/TESTING.md; Calendar copy
correction is separate !68. Verification changes await teammate review on this branch.

## Next

Not active yet. Move a task to Active Tasks only when its owner starts it.

| ID | Task | Implements | Owner |
|----|------|------------|-------|
| T-25 | Import busy times from the iPhone calendar into the session draft (`CalendarService`, `BusySlots`). M3 only if T-19 to T-22 are merged early; otherwise M4. | US-03: AC-17 (F5) | Unassigned |
| T-26 | Recommended times on the Session screen (`Recommender`). | US-05: AC-13 (M4) | Unassigned |
| T-27 | Pick a final time and notify participants. **Team decision needed before M4:** notification option A or B ([design.md §4.5](./design.md#45-notifications-ac-15)). | US-02, US-05: AC-15 (M4) | Unassigned |
| T-28 | Privacy and accessibility pass: limit `availability/{uid}` reads to people who share a session; large text and contrast on every screen. | US-04, US-06: AC-14, AC-16 (M4) | Unassigned |

## Blocked

M3 service dependencies can be worked around with fake services. Calendar Compare remains
blocked by the root-calendar access policy, separately from those implementation dependencies.

| ID | Blocked By | What Is Needed, From Whom |
|----|------------|---------------------------|
| T-23 (deploy job) | Firebase access | A Firebase service account key for project `overlap-b7f52`, stored as a masked, protected GitLab CI/CD variable, from whoever owns the Firebase project (Zachary Fitzpatrick). |
| T-23 (iOS build job) | Course runners | Whether the course GitLab offers a macOS runner. Ask course staff; if not, the iOS build stays a manual check in the README. |
| Calendar Compare (T-21 review) | Root calendars are owner-only | Agree on sharing/access and implement permitted queries. Do not broaden all account reads to bypass this restriction. |

## Milestones

| Milestone | Due | Goal | Acceptance Criteria Targeted | Status |
|-----------|-----|------|------------------------------|--------|
| M1 | Oct 23, 2026 | Project skeleton that builds; UI for all main screens with navigation and mock data; M1 docs and icon done; dummy backend. Demo: show the UI and navigate the pages. | None implemented (UI only, for AC-01, AC-02, AC-04 to AC-09) | [x] |
| M2 | Nov 6, 2026 | Firebase set up; accounts working; a functional, accurate markable shared calendar (F1); design.md complete. Demo: walk through the user stories end to end. | AC-01 to AC-04, AC-09, AC-10 | [x] |
| M3 | Nov 20, 2026 | All must-have features working end to end: sessions, invites, join, persistence, live sync (F2 to F4). Personal calendar integration if time allows (F5). First round of heavy testing. CI pipeline. Checkpoint 2 – Orbit. | AC-05 to AC-08, AC-11, AC-12 (+ AC-17 if time) | [ ] |
| M4 | Dec 4, 2026 | Should-have features: recommended times (F6), privacy, final-time alerts, accessibility pass, bug fixes and polish. | AC-13 to AC-16 | [ ] |
| Final | Dec 4, 2026 | Polished, fully usable app and showcase demo (Checkpoint 3 – Landing). | All must-have and should-have | [ ] |

## Done

Move tasks here when they are merged. Record AI assistance for each task as required by the CS407 Use of Generative AI Policy; cite AI-assisted code in the code itself using the policy's required format.

| ID | Task | Completed | Merge Request | AI Assistance |
|----|------|-----------|---------------|---------------|
| T-20 | Session services, Start/Join screens, invite routing, ViewModel and native Firebase verification (AC-05 to AC-08) | Nov 19, 2026 | #14; !47, !49, !51, !54, !57, !62; reviewed and merged | Kush Arora: [contracts](./docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md), [verification](./docs/ai-assistance/2026-11-18-kush-arora-t20-verification.md), and the per-increment entries in docs/ai-assistance |
| T-14 | Create the Firebase project and integrate Firebase Authentication and account data | Nov 5, 2026 | `FirebaseAuth`, !25. Live AC-01 and AC-02 check carried into T-19. | Zachary Fitzpatrick: see [Firebase dependencies](./docs/ai-assistance/2026-11-01-zachary-fitzpatrick-firebase-dependencies.md). Kush Arora: see [merge resolution](./docs/ai-assistance/2026-11-05-kush-arora-firebase-merge-resolution.md) |
| T-15 | Core calendar interface with correct years, months, and weekdays | Nov 5, 2026 | `feature/T-15-calendar-interface`, `feature/T-15-core` (with `feature/T-15-calendar-screen`, `feature/T-15-month-grid`, `feature/T-15-core-link`) | Claude Code (Claude Opus 5.5); see [design plan](./docs/ai-assistance/2026-11-01-vincent-zhou-t15-design-plan.md) and [implementation](./docs/ai-assistance/2026-11-04-vincent-zhou-t15-implementation.md) |
| T-16 | Calendar day object and availability data structure, saved locally and rebuilt on reopen | Nov 6, 2026 | #10; !32, !33, then the stacked `feature/T-16-*` branches through `feature/T-16-calendar-backend-integration` | Kush Arora: one entry per checkbox in [docs/ai-assistance](./docs/ai-assistance/README.md), from [day model](./docs/ai-assistance/2026-11-06-kush-arora-t16-day-model.md) to [backend integration](./docs/ai-assistance/2026-11-06-kush-arora-t16-calendar-backend-integration.md) |
| T-17 | Save availability to Firestore and compare several accounts | Nov 6, 2026 | `feature/T-17-firebase-availability` | Arsalan Ahmad: see [T-17 availability](./docs/ai-assistance/2026-11-05-arsalan-ahmad-t17-availability.md). Kush Arora: see [save order](./docs/ai-assistance/2026-11-06-kush-arora-t17-save-order.md) |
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
