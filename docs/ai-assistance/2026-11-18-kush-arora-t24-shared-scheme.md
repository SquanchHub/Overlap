# Shared Overlap test scheme

| Field | Detail |
|-------|--------|
| Date | 2026-11-18 |
| Student | Kush Siddarth Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-24 / #18 checklist item 3 |
| Branches and MRs | `fix/T-24-shared-test-scheme`, targets main and depends on !59; review pending |

## What the Assistant Did

- Added the committed shared Overlap scheme with both native test targets, a Debug Test action selecting fake services, and normal Run/Profile/Archive actions using the app's configured backend.
- Added Debug ONLY_ACTIVE_ARCH=YES after the canonical test command exposed a mismatch between app architectures and active Swift package objects on this Intel Mac. The project patch excludes pre-existing local Xcode changes.
- Updated README and test-package wording to describe the native and portable checks accurately.
- Kept existing local catalog edits separate.

## What the Student Did

- Requested separate checklist MRs for teammates to review and merge, with all work under their own account.
- Review/approval and merging remain pending.

## Verification

- The first canonical test attempt failed during linking because active package objects were x86_64 while the app also attempted arm64; the Debug setting above addresses that mismatch.
- The canonical shared-scheme command passed all 95 native unit tests and the UI launch smoke test on iPhone 17 / iOS 26.3. The complete result bundle reports zero failures. XML, project syntax and diff checks pass.
- An earlier successful run could not save its result summary because the disk was full. Removed only this session's unused temporary ARM intermediates and already-used temporary tool dependencies, then repeated the command successfully.
- Native and portable logic had previously passed 95 tests; the separate UI launch smoke test passed.
- Full interaction flows, live Swift adapter verification and physical-device testing remain pending.

## Follow-Ups

- Review/merge !59 and its prerequisites first; this MR targets main.
- Removed the ignored temporary verification scheme after the committed shared scheme passed.
- Finish the remaining native checks and expanded UI flows in their own review increments.
