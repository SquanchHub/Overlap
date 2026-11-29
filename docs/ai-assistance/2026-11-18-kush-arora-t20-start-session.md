# Start Session screen

| Field | Detail |
|-------|--------|
| Date | 2026-11-18 |
| Student | Kush Siddarth Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-20 / #14 checklist item 3 |
| Branches and MRs | `feature/T-20-start-session`; draft MR !51; MR !49 merged; review pending |

## What the Assistant Did

- Replaced the phone-only Start Session form with an injected-service view model and the specified seven-day, 30-minute grid.
- Added name validation, loading/error state, offline retry, account checks, and preservation of the created session across repeated submissions.
- Added a selectable code with a spelled accessibility label, copy action, and native Send Invite sharing using the Core invite message.
- Added localized strings, identifiers, four view-model tests, and documentation updates.
- Preserved existing local project and catalog edits; only the newly added localization keys are staged for this MR.

## What the Student Did

- Requested clean screens and separate commits/MRs for teammate review.
- Student UI testing, code review, approval, and merging remain pending.

## Verification

- `swift test --package-path code`: 64 tests passed, including four new Start view-model tests.
- iOS simulator Debug build, strict formatting of changed Swift files, catalog JSON parsing, and `git diff --check` passed.
- After integrating main, all 112 Core tests and 56 rules emulator tests passed.
- Sharing uses SwiftUI ShareLink; actual share-target interaction, live Firebase creation, and manual AC checks have not been verified.

## Follow-Ups

- Integrated current main (`db8382b`), including merged !49 and !48, without conflicts; retargeted !51 to main.
- Open Availability and the real session route follow in checklist item 5; this screen does not send users into the old local-only grid.
- T-19/T-23 must deploy the reviewed rules before live sessions can work.
