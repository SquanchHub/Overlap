# Specification

**Owns:** what the app should do and what counts as success.
**Does not own:** technologies, storage, or class names (see [design.md](./design.md)); tasks and schedule (see [plan.md](./plan.md)).

**Due:** M1 (initial draft of all sections) · M2 (complete) · Update whenever required behavior changes, *before* changing the code.

[Back to INDEX](./INDEX.md)

---

## 1. Project Idea

**Problem:** [What problem does your app address, and who experiences it?]

**Solution:** [What will the app do about it? Which mobile capabilities does it rely on, such as location, camera, notifications, or offline use?]

**In scope:** [What the app *will* do by the final milestone.]

**Out of scope:** [What the app will *not* do, even if it seems related.]

## 2. Users

**Target users:** [Who will use the app, and in what context? Be specific; "everyone" is not a target audience.]

| ID | User Story | Priority |
|----|------------|----------|
| US-01 | As a [user], I want to [action] so that [benefit]. | Must have |
| US-02 | As a [user], I want to [action] so that [benefit]. | Should have |
| US-03 | As a [user], I want to [action] so that [benefit]. | Nice to have |

## 3. Acceptance Criteria

Write success before code. Each criterion describes **observable behavior** that someone could check without reading the code. Avoid vague goals such as "make it work" or "should be fast."

| ID | Behavior | Observable Result | User Story | Priority |
|----|----------|-------------------|------------|----------|
| *AC-01 (example)* | *Save a valid task offline* | *Entering "&nbsp;&nbsp;Read Chapter 2&nbsp;&nbsp;" saves exactly one task titled "Read Chapter 2."* | *US-01* | *Must have* |
| *AC-02 (example)* | *Reject a blank title* | *An error is shown; no task is created and nothing is saved.* | *US-01* | *Must have* |
| AC-03 | [behavior] | [what a tester sees or can check] | US-[xx] | [priority] |
| AC-04 | [behavior] | [what a tester sees or can check] | US-[xx] | [priority] |

*Delete the example rows and number your own criteria from AC-01.*

## 4. Quality Requirements

**Due: M2.** List two to four requirements that apply across features. Make them observable, like acceptance criteria.

| ID | Requirement | How It Is Checked |
|----|-------------|-------------------|
| QR-01 | [e.g., All must-have features work with airplane mode on.] | [e.g., Repeat must-have AC checks offline.] |
| QR-02 | [e.g., Every interactive element is announced by TalkBack.] | [e.g., Walk through each screen with TalkBack enabled.] |

## 5. Open Questions

- [Unresolved questions about required behavior. Remove each one once it is answered and reflected above.]
