# Native UI-test target

| Field | Detail |
|-------|--------|
| Date | 2026-11-18 |
| Student | Kush Siddarth Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-24 / #18 checklist item 2 |
| Branches and MRs | `fix/T-24-ui-test-target`, targets main and depends on !58; review pending |

## What the Assistant Did

- Added the OverlapUITests target, synchronized source folder, app dependency, product and build settings.
- Added a launch smoke test that explicitly passes `-useFakeServices` and checks the sign-in form.
- Extended only the ignored temporary verification scheme to build/run this target; the committed shared scheme remains the next separate increment.
- Generated the staged project patch from HEAD to exclude pre-existing local Xcode edits. Existing local string changes are preserved.

## What the Student Did

- Requested separate test-target MRs and confirmed work should continue under their own GitLab account.
- Student review and teammate approval/merge remain pending.

## Verification

- Native build-for-testing passed for both targets.
- UI launch smoke test passed on the dedicated iPhone 17 / iOS 26.3 simulator, with zero failures. Strict Swift formatting, project syntax and `git diff --check` passed.
- Full sign-up, Start/Join, pending-invite and availability UI flows remain separate verification work.

## Follow-Ups

- Review/merge !58 first; this MR targets main.
- Commit the shared scheme in checklist item 3, then expand UI flows in checklist item 5.
