# Specification

**Owns:** what the app should do and what counts as success.
**Does not own:** technologies, storage, or class names (see [design.md](./design.md)); tasks and schedule (see [plan.md](./plan.md)).

**Due:** M1 (initial draft of all sections) · M2 (complete) · Update whenever required behavior changes, *before* changing the code.

[Back to INDEX](./INDEX.md)

---

## 1. Project Idea

**Problem:** Finding a meeting time is slow and frustrating for informal groups, such as friend groups, student clubs, and project teams. Members have different schedules that change often, and they don't share any scheduling software. So the group falls back on long group-chat threads, and finding a time gets harder as the group grows past two or three people.

**Solution:** Overlap lets one person start a *session* for an upcoming event and invite others to it. Invites can go to people nearby or to people anywhere, through the phone's built-in share sheet and a session code. Each participant marks when they are free on a shared weekly grid. Overlap combines everyone's availability, shows where it overlaps, and suggests the best times. The host then picks a time and sends an alert to everyone involved. The app relies on these mobile capabilities:

- the system share sheet (Messages, AirDrop, and so on) for invites
- on-device calendar access, so participants can fill in their availability automatically
- notifications, to tell participants about the chosen time
- network sync, so changes show up live on every participant's phone

**In scope:**
- User accounts (sign up, sign in), with the user's sessions and availability synced across their devices
- Starting a session with a generated session code, and inviting people through the share sheet
- Joining a session with a code or invite link
- Marking and confirming availability on a weekly time grid
- A combined grid that shows how many participants are free in each time slot
- Recommended meeting times, ranked by how many participants are free
- Hiding event details, so others see only free or busy
- Pre-filling availability from the user's personal calendar (*could have*)
- Sending participants an alert once the host picks a final time
- Accessibility: high-contrast, readable UI that works at large text sizes and with VoiceOver
- Adding events in user's personal calendar with times filled in

**Out of scope:**
- Editing events in the user's personal calendar (Overlap only reads busy times and adds new events)
- In-app chat or messaging between participants
- Booking rooms or other locations, or video-call links
- Recurring or ongoing team calendars (each session is for one upcoming event)
- Android or web clients
- Payments or ticketing

## 2. Users

**Target users:** Members of informal groups that meet without shared scheduling tools: friend groups planning a hangout, student clubs, and course project teams. One member, the **host**, starts the session. The others, the **participants**, add their availability, often from their phones while on the move or right after an in-person meeting. Some organizers coordinate much larger groups, such as a club-wide event or a protest.

| ID | User Story | Priority |
|----|------------|----------|
| US-01 | As a user, I want to compare my schedule with my friends' schedules, even though they are different and change often, so that we can quickly find a time to hang out. | Must have |
| US-02 | As a session host, I want to invite people quickly, whether they are with me or remote, so that I can schedule an event from anywhere. | Must have |
| US-03 | As a user, I want to connect my existing calendar so that I don't have to enter my schedule by hand every time. | Nice to have |
| US-04 | As a user, I want to share when I'm busy while hiding what I'm doing so that I keep my privacy. | Should have |
| US-05 | As an organizer of a large group (for example, a club event or a protest), I want to see when most people are available so that I can pick a time that works for the largest number of people. | Must have |
| US-06 | As a user with low vision, I want a high-contrast interface that still works at large text sizes so that I can read and mark the availability grid. | Should have |
| US-07 | As a user, I want an account that remembers my sessions and availability so that I can return to a session later, or from another device. | Must have |
| US-08 | As a user, I want to save the people I plan with as friends, shown by name, so that I can add them to a new session without sending each of them a code. | Nice to have |

## 3. Acceptance Criteria

| ID | Behavior | Observable Result | User Story | Priority |
|----|----------|-------------------|------------|----------|
| AC-01 | Create an account | Entering a new email and a valid password, then tapping **Sign up**, opens the Home screen. Signing out and signing back in with the same credentials opens Home again. | US-07 | Must have |
| AC-02 | Reject bad sign-in | Signing in with an unknown email or a wrong password shows an error message, and the app stays on the Login screen. | US-07 | Must have |
| AC-03 | Account syncs across devices | After a user joins a session on one device, signing in with the same account on a second device lists that session on Home, with the same marked times. | US-07 | Must have |
| AC-04 | Home shows the main actions | Home shows **Start Session** and **Join Session** buttons, plus an **Upcoming Events** list of the user's sessions. When there are none, it shows an empty-state message. | US-01 | Must have |
| AC-05 | Start a session | Tapping **Start Session** and entering an event name creates a session and shows a session code. The new session appears in the host's Upcoming Events. | US-02 | Must have |
| AC-06 | Invite through the share sheet | On the Start Session screen, tapping **Send Invite** opens the iOS share sheet with a message containing the session code or link. | US-02 | Must have |
| AC-07 | Join with a valid code | Entering a valid session code on Join Session opens that session's availability grid, with the event name shown. | US-02 | Must have |
| AC-08 | Reject an invalid code | Entering a code that doesn't exist shows an error message. The user joins no session. | US-02 | Must have |
| AC-09 | Mark availability | Tapping a cell on the grid toggles it between available and not available, and **Confirm** saves the selection. Reopening the session shows the same cells marked. | US-01 | Must have |
| AC-10 | Combined availability | The host's view shows, for every time slot, the number of participants who are free (for example, "3/5"), and the numbers add up correctly across all participants' confirmed selections. | US-01, US-05 | Must have |
| AC-11 | Live updates | When a participant confirms new availability, the counts on another participant's open grid update within 5 seconds, without a manual refresh. | US-01, US-05 | Must have |
| AC-12 | Sessions persist | After the app is force-quit and relaunched, all of the user's sessions and their marked availability are still shown. | US-07 | Must have |
| AC-13 | Recommended times | A session with at least two confirmed participants shows a list of up to three recommended time slots. They are ordered by the number of free participants, highest first, and each shows its count. | US-05 | Should have |
| AC-14 | Hide event details | When a user's availability is pre-filled from their calendar, other participants see only the busy slots: no event titles, locations, or notes. | US-04 | Should have |
| AC-15 | Pick a time and alert participants | The host picks a final time slot. Every participant receives a notification with the event name and the chosen time, and the session on Home shows that time. | US-02, US-05 | Should have |
| AC-16 | Large text and contrast | At the largest accessibility text size, every screen's text stays readable, nothing is cut off or overlapping, and all actions can still be reached. Text meets a 4.5:1 contrast ratio. | US-06 | Should have |
| AC-17 | Import personal calendar | After the user grants calendar permission and taps **Import from Calendar**, every slot that overlaps a busy event in their calendars is pre-marked as unavailable, and every other slot in the session's grid is pre-marked as available. Nothing is saved until they tap **Confirm**. If the user denies permission, they can still mark times by hand, with no error. | US-03 | Nice to have |
| AC-18 | Display name | The first time a user signs in, the app asks for their name before showing Home. The name can be changed later from Account. Friends lists show this name, never the email address. | US-08 | Nice to have |
| AC-19 | Add a friend by email | Entering the exact email of another Overlap account on the Friends tab adds each user to the other's friends list, shown by name. An email with no account, or the user's own email, shows an error and adds no one. | US-08 | Nice to have |
| AC-20 | Add friends to a new session | On Start Session, the host can select friends before tapping **Create**. Each selected friend becomes a participant and sees the session on Home without entering a code. The session code and **Send Invite** still work for everyone else. | US-02, US-08 | Nice to have |
| AC-21 | Delete or leave a session | A host can delete a session for everyone. A participant can leave and remove their confirmed availability. Both actions ask for confirmation and remove the session from the affected Home lists. A deleted session's join code stops working. | US-01, US-02 | Nice to have |

For a new session, the host can prefill their draft using busy blocks from Overlap Calendar.
The draft is editable before confirmation. Existing Calendar free-time marks retain their meaning.

## 4. Quality Requirements

| ID | Requirement | How It Is Checked |
|----|-------------|-------------------|
| QR-01 | Information is never shown by color alone. Availability counts and selected or unselected cells also show text or a symbol. | Review each screen in grayscale (Settings → Accessibility → Color Filters). Every state is still distinguishable. |
| QR-02 | VoiceOver announces every interactive element, including each grid cell's day, time, and state, with a meaningful label. | Walk through each screen with VoiceOver on. |
| QR-03 | Touch targets are at least 48 × 48 pt, with at least 8 pt between targets, including grid cells. | Measure in the Xcode view debugger or Accessibility Inspector. |
| QR-04 | Without a network connection, the app shows a clear offline message instead of crashing or losing unsaved selections. | Turn on airplane mode while marking availability, then confirm. Check the message, then reconnect and confirm the selection saves. |

## 5. Resolved Questions (Implementation Decisions) (Previously Open Questions)

- **Are users motivated enough to set up the app, and to get the rest of their group to set it up?**
  *Answer:* Addressed via fast email authentication and frictionless invite sharing via iOS share sheet (`overlap://join?code=...`), making group onboarding seamless.
- **Do invitees need a full account to join a session, or can they join as a guest with just a name?**
  *Answer:* Participants require a full user account (Firebase Auth UID) to join sessions and save availability securely (`availability/{uid}` rules enforce authenticated ownership).
- **How fine is the time grid (15, 30, or 60 minutes), and how many days does one session cover (one week, or a range the host picks)?**
  *Answer:* The time grid uses standardized 30-minute interval blocks configured via `GridSpec`, covering multi-day ranges starting from the host's chosen start date.
- **Which calendars does import support: Apple Calendar only, or also Google and Microsoft calendars?**
  *Answer:* Apple Calendar via iOS EventKit (`EKEventStore`).
- **What happens to a session after its final time passes? Is it archived, deleted, or kept in a history?**
  *Answer:* Sessions are retained in the user's upcoming session list (`SessionList.upcoming`) until finalized or archived.
- **Is there a limit on participants per session, given the large-group use case (US-05)?**
  *Answer:* Designed to support up to 200 participants per session, as validated by Firestore transaction and array-union join limits.
