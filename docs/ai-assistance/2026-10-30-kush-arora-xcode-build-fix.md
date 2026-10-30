# Duplicate Xcode Build Outputs

| Field | Detail |
|-------|--------|
| Date | 2026-10-30 |
| Student | Kush Arora |
| Assistant | Codex (GPT-6) |
| Tasks | T-18; build repair following T-01 |
| Branches and MRs | `fix/T-18-duplicate-build-outputs`; local at verification, with a draft MR targeting `main` requested on push |

## What the Assistant Did

- Reproduced the two build errors: duplicate outputs for `Info.plist` and `.gitkeep`.
- Found that the locally saved Xcode project lacked the folder group's resource exclusions present in the committed project.
- Added `EXCLUDED_SOURCE_FILE_NAMES` for `.gitkeep` and `Info.plist` in Debug and Release. The source plist remains available through `INFOPLIST_FILE` for normal processing.
- Documented the build rule in `design.md` and added the repair as active task T-18 in `plan.md`.
- Updated the repair branch to the latest remote `main`. Staged only the new build settings in the project file, preserving the student's pre-existing Xcode project rewrites as unstaged changes.

## What the Student Did

- Reported the failure after pulling and supplied an Xcode screenshot showing two duplicate-output errors.
- Previously requested separate, naturally named commits and draft merge requests assigned to `@ksarora`.
- No student review, manual verification of the fix, or merge was observed during this repair session.

## Verification

- Before the fix, the simulator build failed with duplicate outputs for the app plist and folder placeholders.
- After the fix, the Debug simulator build passed using the locally rewritten project, with signing disabled.
- A Release simulator build passed from a separate checkout of the staged files, also with signing disabled.
- `plutil` accepted the local project file and source plist. The built Debug app retained the `overlap` invite URL scheme and contained no `.gitkeep` files.
- The staged diff passed whitespace checks. No Swift source files were changed.
- The local Debug build still reported a non-fatal source-plist resource warning. Release reported the non-fatal AppIntents metadata warning. Simulator service diagnostics did not prevent either build.
- Not verified: launching the app, physical-device signing, Xcode GUI re-saving the fixed project, or Firebase behavior.

## Follow-Ups

- Have a teammate review and merge the draft MR; move T-18 to Done after merging.
- Rebuild in the student's open Xcode project. Existing local project rewrites remain uncommitted.
