# T-15 Calendar Design Plan

| Field | Detail |
|-------|--------|
| Date | 2026-11-01 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5) |
| Tasks | T-15 (design only) |
| Branches and MRs | `feature/T-15-calendar-interface`: pushed on 2026-11-04 with the T-15 implementation branches, with an MR to `main`. |

## What the Assistant Did

- Wrote `docs/plans/t-15-calendar-interface.md` using the Elephant-Goldfish Model, and listed it in `INDEX.md`.
- Ran the Elephant phase in a fresh subagent, which read the plan, design, spec, code on `origin/main`, and wireframes.
- Ran three Goldfish tests, each in a fresh subagent. The first returned "not ready" (0 blockers, 10 major, 16 minor). The second and third returned "ready with minor fixes" (0 blockers, 3 major, 8 minor; then 0 blockers, 3 major, 7 minor). Revised the plan after each.
- Identified interference with T-14, T-16, and T-17, and drafted team decisions D1 to D8 with recommendations.
- Wrote throwaway scripts in a scratch folder to render the wireframes, check date behavior, and test the package setup. None are in the repository.

No app code, `design.md`, `spec.md`, or `plan.md` was changed.

## What the Student Did

- Asked for a design plan for their task using the Elephant-Goldfish Model, noting anything that might interfere with teammates' tasks.
- Directed the assistant to create the branch and commit the plan, without pushing.

## Verification

- In a scratch copy of `main` at `d9b2ca0`, with Xcode 27.1 and Swift 6.4: the app built for the iOS Simulator with signing off. `swift build` in `OverlapCore` failed because the package is empty. With one source file and one test added, `swift test` passed.
- The plan's date anchors were run through Foundation in a throwaway script and matched.
- Not verified: anything in the plan compiling or laying out as described, Xcode's effect on `project.pbxproj`, string catalog auto-extraction, contrast figures, and `swift test` on Windows.
- The final text, revised after the third Goldfish test, was not retested.

## Follow-Ups

- Vincent reviews the plan and posts decisions D1 to D8 to the team. None is answered yet.
- The CS407 citation format for AI-assisted code is not in the repository and must come from the policy before implementation.
- T-14, T-16, and T-17 owners settle who owns the availability model (D1). No code branches exist for those tasks yet, so the T-16 and T-17 conflicts are forecasts.
- The T-05 app icon is not in the app, because `Assets.xcassets` is absent from `main`. Flag this to Zachary Fitzpatrick.
