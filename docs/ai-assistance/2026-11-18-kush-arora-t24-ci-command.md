# Native test command handover

| Field | Detail |
|-------|--------|
| Date | 2026-11-18 |
| Student | Kush Siddarth Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-24 / #18 checklist item 6 |
| Branches and MRs | `docs/T-24-test-command`, targets main; depends on !63; review pending |

## What the Assistant Did

- Documented the working root-level xcodebuild test command for T-23, simulator selection, fresh result bundles and artifact collection. Ignored generated result bundles and the documented test-results directory.
- Clarified that the shared scheme selects fake services and CI must never opt into live Firebase verification; normal tests do not need Firebase credentials.
- Updated README links and the active plan's review/progress references. Left T-23's pipeline and Vincent's T-22 implementation to their owners.

## What the Student Did

- Requested incremental MRs for teammates to review/merge, and confirmed that Vincent's screens should remain his task.
- Required all own commits/pushes/MRs to use @ksarora. Review and merging remain pending.

## Verification

- The shared-scheme command structure has been verified locally: 99 native app tests pass with live testing skipped, and all five UI tests pass. Core tests pass 112 tests; portable app tests pass 99 tests.
- Documentation link/diff checks pass. This increment changes documentation and artifact ignore rules, with no test or app logic changes, so it does not repeat the suites.
- GitLab runner execution and Windows checks were not performed. Existing repository-wide format warnings remain T-23 work.
- Shared-grid toggle/confirm, two-device UI and offline force-quit acceptance checks remain pending T-22.

## Follow-Ups

- T-23 can use the documented command on a macOS runner after the test-target/scheme MRs merge in order.
- Keep checkbox 5 open for the remaining shared-grid UI flow.
