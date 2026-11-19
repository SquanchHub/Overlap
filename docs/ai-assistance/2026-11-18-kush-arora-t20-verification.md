# Session submission and native adapter verification

| Field | Detail |
|-------|--------|
| Date | 2026-11-18 |
| Student | Kush Siddarth Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-20 / #14 checklist item 6 |
| Branches and MRs | `feature/T-20-session-verification`, targets main and depends on !61; review pending |

## What the Assistant Did

- Added concurrent-submission and account-change tests against the real Start/Join ViewModels with delayed service responses.
- Added an explicitly opted-in native Firebase test; default test runs skip remote operations. It records temporary-account cleanup information without credentials before creating data.
- Documented the opt-in and operator cleanup contract in design.md, and prepared temporary admin cleanup outside the repository.
- Preserved pre-existing local project/catalog edits.

## What the Student Did

- Authorized session implementation and live verification with access to Firebase; approved deploying the reviewed rules in an earlier increment.
- Required separate MRs, natural commits, and their own account for pushes/authorship. Teammate review/merge remains pending.

## Verification

- All 99 portable app tests pass, including the four new delayed-response cases. The native live adapter test passes on iPhone 17 / iOS 26.3.
- Removed its two temporary accounts and five created documents; account and document absence verified. Xcode shut down the simulator after testing, so cleanup read the manifest directly from this dedicated simulator's app container.
- Normal shared-scheme native regression passes: 99 executed app tests and the live check skipped by default (100 discovered). New Swift format and diff checks pass.
- IAM preflight confirms administrator access for lookup and deletion of temporary verification records and accounts.
- Physical-device, two-device UI and offline force-quit acceptance checks are not claimed.

## Follow-Ups

- Merge prerequisites first. Shared-grid/Home UI remains T-22.
