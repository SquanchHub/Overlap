# Checkpoint 1 Slides

| Field | Detail |
|-------|--------|
| Date | 2026-10-28 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5), in the Claude desktop app |
| Tasks | none (Checkpoint 1 presentation, not a plan.md task) |
| Branches and MRs | `docs/checkpoint-1-slides` (this entry; open) |

## What the Assistant Did

- **Slides:** filled in the course's Checkpoint 1 slide template and saved it as `docs/Checkpoint1-Slides.pptx`. Content came from README.md, spec.md, design.md, plan.md, docs/ROLES.md, and the git history (for each member's contributions). The assistant wrote the wording of the challenges, key lesson, mentor question, and the week-by-week M2 split; these are its suggestions, not team decisions.
- **Screenshots:** built the app from `main` (plus Vincent's uncommitted `AccountView.swift` edit) in the iOS Simulator, signed in as a test user by setting the `overlap.activeUser` default, created a sample session ("CS407 Team Sync"), and captured the Login, Home, Start session, and Mark my times screens for slides 3 and 5.
- **INDEX.md:** listed the new slides file under Supporting Documents.
- Installed LibreOffice on Vincent's Mac (with Vincent's approval) to render the slides for a visual check.

## What the Student Did

- Asked for the template to be filled from the project, chose to install LibreOffice for the visual check, and asked for the deck to be added to `docs/` on a new branch with an MR.

## Verification

- Ran the pptx file validator (passed) and rendered every slide with LibreOffice to check for overflow and alignment. The template's Red Hat fonts weren't installed, so the render used a substitute font.
- **Not verified:** the deck hasn't been opened in PowerPoint or Google Slides, and the team hasn't reviewed the content.

## Follow-Ups

- Speaker notes still say `PRESENTER: [Name]`; assign presenters.
- Slide 3 should name a piece of wireframe feedback and the change made; the assistant didn't know the feedback.
- Replace T-IDs with GitLab issue numbers if the course expects them, and add a direct link to the M2 board.
