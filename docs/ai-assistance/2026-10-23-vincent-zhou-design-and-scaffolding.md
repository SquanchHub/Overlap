# Design, README, and Code Scaffolding

| Field | Detail |
|-------|--------|
| Date | 2026-10-23 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5), in the Claude desktop app |
| Tasks | T-13 (data model and Firebase choice in design.md); setup toward T-01; README sections from T-01 and T-04 |
| Branches and MRs | !6 `docs/spec-clarify-calendar-scope` (merged by Vincent Zhou) · `docs/readme-design` (merged by Arsalan Ahmad) · `chore/code-scaffolding` (merged by Arsalan Ahmad) · `docs/ai-assistance-log` (this entry; open) |

## What the Assistant Did

- **spec.md:** committed Vincent's one-line change to the out-of-scope list ("Overlap only reads busy times and adds new events") on a new branch, pushed it, and opened MR !6.
- **design.md, first draft:** proposed the architecture and tech stack: native SwiftUI (MVVM) on Firebase, plus an `OverlapCore` Swift package that builds and tests on Windows, so the two Windows teammates can own tested code without Xcode. Included the data model, the tech stack table, and design decisions.
- **README.md:** wrote the project description, fixed a typo in Kush's email, removed the template note, and added the planned `code/` layout, setup steps for macOS (Xcode) and Windows (VS Code), and planned check commands.
- **Device testing question:** explained the options for testing on the team's iPhones (free Apple ID through a Mac, TestFlight with a paid or university developer account). No files changed.
- **Goldfish tests:** ran two reviews of design.md with fresh AI subagents that had no prior context. Each checked whether design.md alone was enough to implement tasks.
- **design.md, detailed version:** fixed every goldfish finding and expanded the design so it can be implemented directly. Added screen specs with accessibility identifiers, navigation, the Firestore schema and full security rules, the create, join, confirm, import, and final-time flows, offline behavior, ViewModel behavior, `OverlapCore` and service API signatures, minimum tests, and proposed defaults for the spec's open questions. Also linked `docs/Wireframes.pdf`.
- **Scaffolding:** created the `code/` folder tree from design.md §5.1 (with `.gitkeep` placeholders), `OverlapCore/Package.swift`, the Firebase config files (`firebase.json`, `.firebaserc`, `package.json`, a deny-all `firestore.rules` placeholder), and the root `.gitignore` and `.gitattributes`. Updated the required Node.js version to 24.12 in design.md and README.md. No app code.
- **Git:** created branches, merged `main` into `docs/readme-design`, pushed branches, wrote MR descriptions with pre-filled MR links, and pruned merged local branches.
- **M1 check:** listed remaining M1 documentation gaps (placeholder `icon.png`, template text in CONVENTIONS.md, out-of-date plan.md).
- **This log:** created `docs/ai-assistance/`, this entry, and `AGENTS.md` / `CLAUDE.md` with the rule to add an entry before pushing.

## What the Student Did

- Directed each step: asked for the tech-stack plan around the Xcode / Windows split, the README update, the goldfish tests, the level of detail in design.md, the scaffolding, and this log.
- Approved each commit and push, and accepted the Xcode license on the Mac.
- Merged !6. The MRs for `docs/readme-design` and `chore/code-scaffolding` were opened from the assistant's pre-filled links and merged by Arsalan Ahmad.

## Verification

- design.md: two goldfish reviews by fresh subagents; the second rated it "ready with minor fixes", and those fixes were applied. A third review of the final version was not run.
- Scaffolding: the JSON config files parse, and `swift package dump-package` accepts `Package.swift`. `swift build` fails as expected until `OverlapCore` has a source file.
- **Not verified:** the README check commands (no Xcode project yet), `npm install`, and the Firebase emulators.

## Follow-Ups

- Team decisions in design.md: notification approach (§6) and the proposed defaults (§7).
- Update plan.md tasks T-10 and T-11 (one shared Session screen) and spec.md AC-17 wording, if the team agrees with the design.
- M1 gaps: replace the placeholder `docs/assets/icon/icon.png`, fill in the template sections of CONVENTIONS.md, and update plan.md's Active and Done tables.
- Kush: create `Overlap.xcodeproj` in `code/` (T-01), reusing the scaffolded folders and `.gitignore`.
