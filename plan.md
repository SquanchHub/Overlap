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
| T-32 icon follow-up | Match the installed app icon and sign-in logo to the documented calendar artwork. Other T-32 release-readiness work remains Next. | QR-01 (visual consistency) | Kush Arora | `fix/T-32-app-logo`; awaiting review |
| T-24 follow-up | Verify merged main with default tests and explicit live Firebase UI/native checks; record Calendar/session offline queues, relaunch behavior, cleanup and remaining product gaps. Original T-24 checklist remains done below. | AC-01, AC-02, AC-05 to AC-12 | Kush Arora | MR !70, `fix/T-24-app-verification`; verified, awaiting review/merge |
| T-27 | Basic final-time selection from Group/recommendations, shared final-time display and Apple event editor. Notifications wait for the team decision; import and other open dependencies remain out of scope. | US-02, US-05: AC-15 (partial) | Kush Arora | #23; !73 merged; !74 shared banner and !75 Apple editor awaiting review. Basic flow passes native UI checks; notifications blocked on team choice. |
| T-19 | Session models and session security rules. Add `Session`, `GridSpec`, `SessionCode`, `InviteLink`, and `SessionList` to `OverlapCore`, with the tests in design.md §5.3. Add the `sessions` and `sessionCodes` rules from design.md §4.2, with emulator tests. Deploy the rules to the real Firebase project (`overlap-b7f52`), and record the live AC-01 and AC-02 check that T-14 left open. | US-02, US-07: AC-05, AC-07, AC-08 (models and rules); AC-01, AC-02 (live check) | Zachary Fitzpatrick | Issue: to be created; `feature/T-19-session-models-rules` |
| T-22 | Session screen, Home, and offline. Build the shared Session screen (`SessionView`, grid, day list, cells) on `SessionViewModel`, with **My Times** and **Group** modes, replacing `AvailabilityView` and the mock `BestTimesView`. `HomeViewModel` lists upcoming sessions from Firestore through `SessionList.upcoming`. Turn on Firestore's persistent cache, add `ConnectivityMonitor` and the offline banners, and remove the phone-only session storage from `SessionStore`. Verify AC-03 on two devices and AC-12 after a force-quit. | US-01, US-05, US-07: AC-03, AC-04, AC-09 to AC-12 (screens) | Vincent Zhou | Issue: to be created; `feature/T-22-session-screen-home` |
| T-23 | CI/CD pipeline. Add `.gitlab-ci.yml` with the jobs in design.md §5.6: `OverlapCore` tests and `swift format lint` on Linux, and the Firestore rules tests on the emulator (Node 24, committed `package-lock.json`). Add an iOS simulator build job if a macOS runner is available. Add a manual job on `main` that deploys the Firestore rules to `overlap-b7f52` from a masked CI/CD variable. Point `.firebaserc` at the real project for deploys; tests keep `demo-overlap`. Update the README Checks and the Definition of Done. | All user stories (checks on every merge request) | Zachary Fitzpatrick | Issue: to be created; `chore/T-23-ci-pipeline` |

**M3 status (Nov 19):** T-20, T-21, and T-24 are done (see Done). Still open before the Nov 20 checkpoint:

- **T-19:** the session models and rules are merged (!43, !45), and the reviewed rules were deployed to `overlap-b7f52` on Nov 18 after all 56 emulator tests passed. The live AC-01 and AC-02 checks now pass through the production-backed UI run recorded in TESTING.md; final T-19 close-out remains with its owner.
- **T-22:** the shared Session screen and the Firebase Home list are merged (!65). The live app's online force-quit/relaunch check now passes on the simulator (AC-12). Two-device AC-03 and relaunch with the entire device offline still need hands-on checks.
- **T-23:** starter `.gitlab-ci.yml` is merged in `33d1937`: Core tests and nonblocking formatting are enabled; rules, iOS and deployment jobs remain commented out. Runner execution is not claimed by this verification.

The Nov 12 Firebase review, the Nov 18 rule deployment and live checks, and the native test results are recorded in [TESTING.md](./docs/TESTING.md). Root calendars stay owner-only; T-28 decides what happens to Compare.

Kush's requested verification follow-up: default native 112 unit + six UI tests, portable app 112,
Core 112, emulator 56 and 14 live backend checks passed. Expanded native offline queues and the
production-backed UI/relaunch flow passed. All disposable data was removed and verified absent.
See docs/TESTING.md. MR !68 corrects the Calendar saved notice; MR !70 contains the verification
coverage/report. Existing M4 tasks and owner assignments below are retained.

## Next (M4, due Dec 4)

Not active yet. Move a task to Active Tasks only when its owner starts it.

| ID | Task | Implements | Owner |
|----|------|------------|-------|
| T-25a | Import busy times from the iPhone calendar (EventKit) into the session draft: `BusySlots` in `OverlapCore` with tests, `CalendarService`, the **Import from Calendar** button, and the plain note when calendar access is denied. Covers Google and Outlook accounts added in iOS Settings. Only busy slots are saved, never event details; add a rules test for that. | US-03, US-04: AC-17, AC-14 | Unassigned |
| T-25b | Stretch: connect Google Calendar directly. Google sign-in, the free/busy request, and tokens kept in the Keychain only. The Google Cloud app stays in Testing mode with team and TA accounts as test users; document the setup in the README. Hidden in Release builds until Google verifies the scope. Starts after T-25a. | US-03: AC-17 | Unassigned |
| T-25c | Stretch: connect Outlook directly. Microsoft Entra app registration, MSAL sign-in, and `calendarView` with `Calendars.ReadBasic`, keeping only start and end times; tokens in the Keychain only. Starts after T-25a. | US-03: AC-17 | Unassigned |
| T-28 | Friends and Compare: decide whether to rebuild them on session data participants may read, or remove or hide them for the demo. Keep root calendars owner-only. Resolves the Calendar Compare row under Blocked. | US-04 | Unassigned |
| T-29 | Accessibility and UI consistency pass: every screen at the largest text size, in grayscale, and with VoiceOver; 48 pt touch targets; 4.5:1 contrast; consistent dark mode and styling. Record results in TESTING.md. After T-26 and T-27. | US-06: AC-16, QR-01 to QR-03 | Unassigned |
| T-30 | Testing round 2 and bug fixes: the full flow on two real devices (accounts, start, invite, join, confirm, offline, relaunch, final time); UI tests in CI if a runner is available; bugs logged as issues and fixed; TESTING.md and Known Issues updated. | All must-have and should-have criteria | Unassigned |
| T-31 | Final demo and docs: demo script, demo accounts and session, README update, answers to spec.md's open questions, and plan.md closed out for Checkpoint 3 on Dec 4. | All | Unassigned |
| T-32 | App Store readiness (not submission): build with Xcode 26; app icon; iPhone-only or full iPad support; version, build, and signing settings; no fake services or placeholder screens in Release; in-app account deletion with rules and tests; `PrivacyInfo.xcprivacy`; privacy policy URL and App Privacy answers; calendar usage text; `ITSAppUsesNonExemptEncryption`; reviewer demo account and notes; listing text and screenshots. Record everything in `docs/app-store.md`; anything that needs a paid developer account is listed there as a follow-up. | QR-01 to QR-04 (release readiness) | Kush Arora |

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
| T-26 | Recommended times on the Session screen: `Recommender` in `OverlapCore`, `SessionViewModel.recommendations`, and the Best times rows in Group mode | Nov 19, 2026 | !71 (`feature/T-26-recommended-times`). Tested on Linux; no Mac build or look at the Best times rows was recorded before merging. The host's **Pick** button is T-27. | Claude (Claude Opus 5.5) at Arsalan Ahmad's direction: see [T-26](./docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md) and [close-out](./docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-done.md) |
| T-20 | Session services, Start/Join screens, invite routing, ViewModel and native Firebase verification (AC-05 to AC-08) | Nov 19, 2026 | #14; !47, !49, !51, !54, !57, !62; reviewed and merged | Kush Arora: [contracts](./docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md), [verification](./docs/ai-assistance/2026-11-18-kush-arora-t20-verification.md), and the per-increment entries in docs/ai-assistance |
| T-24 | Make the app tests runnable: native unit and UI test targets, the shared Overlap scheme, session UI flows, and portable test integration | Nov 19, 2026 | #18; !58, !59, !60, !61, !63, !64, !66, !67 | Kush Arora: one entry per increment in docs/ai-assistance, from [unit target](./docs/ai-assistance/2026-11-18-kush-arora-t24-unit-target.md) to [test integration](./docs/ai-assistance/2026-11-19-kush-arora-t24-test-integration.md) |
| T-21 | Session availability and live group counts: Core types, availability rules, `AvailabilityService`, `DraftStore`, and `SessionViewModel` | Nov 18, 2026 | !48, !50 (`feature/T-21-session-availability`), !56 (`feature/T-21-session-viewmodel`); calendar Firebase follow-up !44. App tests run on a Mac before merging. | Claude (Claude Opus 5.5) at Arsalan Ahmad's direction: see [part 1](./docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md), [merge and citations](./docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-merge-and-citations.md), [part 2](./docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-viewmodel.md), and [close-out](./docs/ai-assistance/2026-11-19-arsalan-ahmad-t21-done.md) |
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
