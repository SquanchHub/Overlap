# Plan

**Owns:** the current task and what comes next.
**Does not own:** required behavior (see [spec.md](./spec.md)); how the app is built (see [design.md](./design.md)).

**Only this file activates work.** A task may be started, by a teammate or an AI assistant, only when it appears under **Active Tasks**.

**Due:** M4 and Final, Dec 4, 2026 · Update whenever a task starts, finishes, or is blocked.

[Back to INDEX](./INDEX.md)

---

## Current Milestone

**M4 and Final**, both due **Dec 4, 2026** (Checkpoint 3 – Landing). M3 closed on Nov 29; see [M3 close-out](#m3-close-out-nov-29) below.

**Goal:** Should-have features and polish: calendar import (AC-17), the Friends and Compare decision, an accessibility pass (AC-16), a second testing round on real devices, App Store readiness, and the final demo. Final-time notifications (AC-15) are a stretch goal (T-33).

**Order of work:** feature work merges by **Tue Dec 1** (feature freeze). Dec 2 is the accessibility pass and testing round 2 (bug fixes only). Dec 3 is the demo script, TESTING.md and a rehearsal. T-25b and T-25c start only after their must-do tasks are merged. T-33 is active under GitLab #23.

**Mac and Windows split:** `OverlapCore`, rules, and CI work can be done without Xcode. Work in the app target needs a Mac, and every merge request that changes it is run on a Mac before merging ([design.md §5.5](./design.md#55-working-on-windows-vs-code)).

## Active Tasks

Every M4 task with an owner on its GitLab issue is listed here. Each team member should have no more than two tasks they are actively coding at once.

| ID | Task | Implements (user stories: criteria) | Owner | Issue / Branch |
|----|------|------------|-------|----------------|
| T-30 | Testing round 2 and bug fixes: the full flow on two real devices (accounts, start, invite, join, confirm, offline, relaunch, final time); UI tests in CI if a runner is available; bugs logged as issues and fixed; TESTING.md and Known Issues updated. Includes the two hands-on checks carried over from T-22: AC-03 on two devices, and relaunch with the whole device offline (AC-12). | All must-have and should-have criteria | Zachary Fitzpatrick | #26 |
| T-31 | Final demo and docs: demo script, demo accounts and session, README update, answers to spec.md's open questions, and plan.md closed out for Checkpoint 3 on Dec 4. | All | Arsalan Ahmad, with Zachary Fitzpatrick | #27 |
| T-32 | App Store readiness (not submission): build with Xcode 26; app icon; iPhone-only or full iPad support; version, build, and signing settings; no fake services or placeholder screens in Release; in-app account deletion with rules and tests; `PrivacyInfo.xcprivacy`; privacy policy URL and App Privacy answers; calendar usage text; `ITSAppUsesNonExemptEncryption`; reviewer demo account and notes; listing text and screenshots. Record everything in `docs/app-store.md`. Kush Arora has a paid Apple Developer account, so signing and TestFlight steps can be done rather than only listed. | QR-01 to QR-04 (release readiness) | Kush Arora | #28 |
| T-33 | Send final-time FCM push alerts for T-27. Verify with a participant app in the background and after closing it. | US-02, US-05: AC-15 | Kush Arora | #23; `feature/T-33-final-time-push` |
| T-34 | Add private busy blocks to Calendar and use them to prefill editable host availability for new sessions. | US-03, US-04: AC-14 | Kush Arora | `feature/T-34-calendar-busy-drafts` |
| T-35 | Friends and display names ([design.md §4.10](./design.md#410-friends-and-display-names-t-35-m4)): users set a name the first time they sign in and can change it in Account; add friends by email (instant and mutual) on the Friends tab, shown by name; select friends on Start Session to add them as participants, alongside the code and **Send Invite**. Core models, rules with emulator tests, fake and Firestore services, and ViewModel tests. Needs a Mac build and a rules deploy before it works in the live app. | US-08: AC-18, AC-19, AC-20 | Arsalan Ahmad | Issue: to be created; `feature/T-35-friends` |
| T-36 | Let hosts delete sessions and participants leave. Confirm destructive actions and update session membership and availability atomically. | AC-21 | Kush Arora | `feature/T-36-delete-leave-session` |

## Next (M4 stretch, due Dec 4)

Unassigned stretch tasks. Move a task to Active Tasks when someone takes it and starts it.

| ID | Task | Implements | Owner | Issue |
|----|------|------------|-------|-------|
| T-25b | Stretch: connect Google Calendar directly. Google sign-in, the free/busy request, and tokens kept in the Keychain only. The Google Cloud app stays in Testing mode with team and TA accounts as test users; document the setup in the README. Hidden in Release builds until Google verifies the scope. Starts after T-25a. | US-03: AC-17 | Unassigned | #20 |
| T-25c | Stretch: connect Outlook directly. Microsoft Entra app registration, MSAL sign-in, and `calendarView` with `Calendars.ReadBasic`, keeping only start and end times; tokens in the Keychain only. Starts after T-25a. | US-03: AC-17 | Unassigned | #21 |

## M3 close-out (Nov 29)

M3 closed with every must-have flow working end to end on Firebase. Moved to Done: T-19, T-22, T-23 (starter pipeline), T-24 follow-up, T-27 (basic flow), and the T-32 icon fix. Carried forward:

- **T-22 hands-on checks** (AC-03 on two devices; relaunch with the device fully offline) move into T-30.
- **T-23 remaining jobs** (rules tests, iOS build, rules deploy) stay commented out in `.gitlab-ci.yml`; see Blocked.
- **T-27 notifications** become stretch task T-33. AC-15 is partly met: the host picks a time and everyone sees it on Home and in the session, but no notification is sent.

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
| M3 | Nov 20, 2026 | All must-have features working end to end: sessions, invites, join, persistence, live sync (F2 to F4). Personal calendar integration if time allows (F5). First round of heavy testing. CI pipeline. Checkpoint 2 – Orbit. | AC-05 to AC-08, AC-11, AC-12 (+ AC-17 if time) | [x] (closed Nov 29; AC-17 moved to T-25a) |
| M4 | Dec 4, 2026 | Should-have features: recommended times (F6), privacy, final-time alerts (stretch, T-33), accessibility pass, bug fixes and polish. | AC-13 to AC-16 | [ ] |
| Final | Dec 4, 2026 | Polished, fully usable app and showcase demo (Checkpoint 3 – Landing). | All must-have and should-have | [ ] |

## Done

Move tasks here when they are merged. Record AI assistance for each task as required by the CS407 Use of Generative AI Policy; cite AI-assisted code in the code itself using the policy's required format.

| ID | Task | Completed | Merge Request | AI Assistance |
|----|------|-----------|---------------|---------------|
| T-29 | Accessibility and UI consistency pass: every screen passes Xcode's accessibility audit at the default size, the largest accessibility size, and in dark mode; 4.5:1 contrast (`SecondaryText`); 48 pt touch targets 8 pt apart; Dynamic Type layouts; VoiceOver labels. Results in TESTING.md. | Dec 2, 2026 | #25; !80 (`feature/T-29-accessibility`). The VoiceOver walk-through (QR-02) and a Color Filters grayscale check on a device were not run. | Claude Code (Claude Opus 5.5) at Vincent Zhou's direction: see [T-29](./docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md) |
| T-25a | Import busy times from the iPhone calendar (EventKit) into the session draft: `BusySlots` in `OverlapCore` with tests, `CalendarService`, the **Import from Calendar** button, and the plain note when calendar access is denied. Covers Google and Outlook accounts added in iOS Settings. Only busy slots are saved, never event details; add a rules test for that. | Nov 29, 2026 | #19; !78 (`feature/T-25a-calendar-import`). Tested on the simulator and the rules emulator; the real-device checks for AC-17 and AC-14 are still open (see TESTING.md). | Claude Code (Claude Opus 5.5) at Vincent Zhou's direction: see [T-25a](./docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md) |
| T-28 | Friends and Compare: decide whether to rebuild them on session data participants may read, or remove or hide them for the demo. Keep root calendars owner-only. Resolves the Calendar Compare row under Blocked. (Compare row hidden for demo). | Dec 1, 2026 | #24 | None recorded |
| T-32 (icon fix) | Match the installed app icon and sign-in logo to the documented calendar artwork | Nov 20, 2026 | !76 (`fix/T-32-app-logo`). The rest of T-32 is in Next. | Kush Arora: see [app logo](./docs/ai-assistance/2026-11-20-kush-arora-app-logo.md) |
| T-27 | Basic final-time selection: the host picks a time from Group mode or the recommendations, everyone sees it in the session banner and on Home, and **Add to Calendar** opens the Apple event editor. Notifications split off to T-33. | Nov 20, 2026 | #23; !73, !74, !75 | Kush Arora: see [pick time](./docs/ai-assistance/2026-11-19-kush-arora-t27-pick-time.md), [final-time banner](./docs/ai-assistance/2026-11-19-kush-arora-t27-final-time-banner.md), and [Add to Calendar](./docs/ai-assistance/2026-11-19-kush-arora-t27-add-to-calendar.md) |
| T-24 follow-up | Verify merged main with the default tests and live Firebase UI and native checks; record offline queues, relaunch behavior, and cleanup | Nov 19, 2026 | !70 (`fix/T-24-app-verification`) | Kush Arora: see [live verification](./docs/ai-assistance/2026-11-19-kush-arora-t24-live-verification.md) |
| T-23 | Starter CI pipeline: `.gitlab-ci.yml` with `OverlapCore` tests and nonblocking formatting. The rules, iOS build and deploy jobs are still commented out (see Blocked). Runner execution was not checked during close-out. | Nov 19, 2026 | !46 (`zrfitzpatric-main-patch-83949`) | None recorded |
| T-22 | Shared Session screen (My Times and Group modes) and the Firebase Home list; online force-quit and relaunch verified on the simulator (AC-12). Two-device AC-03 and fully offline relaunch moved to T-30. | Nov 19, 2026 | !65 (`feature/T-22-session-screen`) | Claude Code (Claude Opus 5.5) at Vincent Zhou's direction: see [T-22](./docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md) |
| T-19 | Session models and session security rules; rules deployed to `overlap-b7f52` on Nov 18 after 56 emulator tests passed; live AC-01 and AC-02 checks pass (see TESTING.md) | Nov 18, 2026 | !43, !45 | Kush Arora: see [main consistency review](./docs/ai-assistance/2026-11-12-kush-arora-main-firebase-consistency.md) |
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
