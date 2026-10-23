# AI Assistance Log

**Owns:** a record of every working session in which an AI assistant (Claude Code, ChatGPT, Copilot, Cursor, and so on) helped with this repository.
**Does not own:** the per-task summary in [plan.md](../../plan.md)'s Done table, or the citations the CS407 Use of Generative AI Policy requires inside AI-assisted code. Do both of those as well.

[Back to INDEX](../../INDEX.md)

---

## Rules

- **One file per session.** A session ends when its work is pushed.
- **Add the entry before you push.** Commit it on the same branch as the work, so it goes through the same merge request. AI assistants working in this repository follow this rule too (see [AGENTS.md](../../AGENTS.md)).
- **Name the file** `YYYY-MM-DD-<your-name>-<topic>.md`, for example `2026-10-23-vincent-zhou-design-and-scaffolding.md`. If you have two sessions on the same day, use different topics.
- **Be factual.** Record what the assistant did and what the student did. Don't claim a review or a test that didn't happen.
- **Never paste secrets** (API keys, passwords, `GoogleService-Info.plist` contents) into an entry.

## Entry Template

Copy this into a new file and fill in every section.

```markdown
# <Topic>

| Field | Detail |
|-------|--------|
| Date | YYYY-MM-DD |
| Student | <Full name> |
| Assistant | <Tool and model, e.g., Claude Code (Claude Opus 5.5)> |
| Tasks | <T-xx IDs, or "none" with a reason> |
| Branches and MRs | <branch names, MR links or numbers, and status: merged, open, or local only> |

## What the Assistant Did

- <Each piece of work, with the files it created or changed>

## What the Student Did

- <Prompts and direction, decisions made, edits, reviews, merges>

## Verification

- <Tests, checks, or reviews that were run, and their results>
- <Anything not verified>

## Follow-Ups

- <Open decisions or work this session left for the team>
```
