# T-17 availability save ordering review and fix

| Field | Detail |
|-------|--------|
| Date | 2026-11-06 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-17 |
| Branches and MRs | `feature/T-17-firebase-availability`, !31 (open, authored by Arsalan Ahmad); isolated local branch `fix/T-17-availability-save-order` |

## What the Assistant Did

- Reviewed Arsalan's MR and reproduced the initial-snapshot overwrite with the unchanged store and controlled Firestore callback doubles.
- Updated design.md before implementing `AvailabilityDraft` in OverlapCore to retain edited days until matching acknowledged snapshots arrive, including cleared days.
- Integrated the draft into `FirestoreDayMarksStore`, including immediate pending status after local edits, and added six regression tests.
- Updated docs/TESTING.md. Kept Arsalan's original commit and MR authorship intact; the follow-up commit uses Kush's existing Git identity.

## What the Student Did

- Requested review and approval only if the MR was sound.
- Requested a fix after the review found data loss, and directed that the MR remain owned by Arsalan.
- Did not manually edit or verify the fix during this session.

## Verification

- Original review: simulator build passed; all 51 core tests passed.
- Fix: all 57 core tests passed on macOS. The original controlled-callback reproduction now retains both selected hours in the next write.
- Changed Swift files pass format lint and the diff passes whitespace checks. Repository-wide format lint still reports pre-existing warnings in untouched files.
- Simulator build of the fix passed using the real Firebase SDK (iOS Simulator, Debug, signing disabled). Xcode reports the existing Info.plist resource-phase warning.
- Live Firebase authentication, server synchronization, offline relaunch, and security-rules emulator tests were not verified during this session. The callback reproduction uses a Firestore test double.
- The main checkout's uncommitted string-catalog changes were left untouched.

## Follow-Ups

- Verify persistence and multi-device updates against the team's Firebase project before declaring those acceptance checks complete.
