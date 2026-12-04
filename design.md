# Design

**Owns:** how the UI, state, and storage work together to meet the acceptance criteria in [spec.md](./spec.md).
**Does not own:** required behavior (see [spec.md](./spec.md)); tasks and schedule (see [plan.md](./plan.md)).

**Due:** M2 · Update whenever the structure of the app changes.

[Back to INDEX](./INDEX.md)

---

> **Status: draft proposal.** The team has not yet agreed on this. Choices marked **(proposed)** need a team decision; record the outcome in [§6 Design Decisions](#6-design-decisions). Defaults chosen for the spec's open questions are listed in [§7](#7-answers-to-specs-open-questions-proposed).
>
> This document is written so that a teammate or an AI assistant can implement a task from it without other context. If something you need is missing, add it here before writing the code.

## 1. Architecture Overview

Overlap is a native iOS app (SwiftUI, MVVM) backed by Firebase. The code has two parts, so that teammates on Windows can work on and test real app logic without Xcode:

- **`OverlapCore`**: a plain Swift package with no UI or Apple-only frameworks. It holds the data models, grid geometry, availability merging, recommendation ranking, session codes, and calendar busy-time conversion. It builds and tests on macOS **and** Windows.
- **`Overlap` app target**: SwiftUI views, ViewModels, and *services* that talk to Firebase, EventKit, the network monitor, and notifications. It builds only in Xcode on a Mac.

```mermaid
flowchart LR
    subgraph App["Overlap app (Xcode, macOS only)"]
        UI[SwiftUI Views] -->|user events| VM[ViewModels]
        VM -->|UI state| UI
        VM --> P[Service protocols]
        P --> FB[Firebase services]
        P --> DEV[Device services: EventKit, network, drafts, notifications]
        P --> FAKE[Fake services: M1 mocks and UI tests]
    end
    subgraph Core["OverlapCore package (macOS + Windows)"]
        M[Models]
        L[Grid geometry, merging, ranking, codes, busy slots]
    end
    VM --> L
    P --> M
    FB --> Auth[Firebase Auth]
    FB --> FS[(Cloud Firestore)]
    FS --> CF[Cloud Function] --> FCM[Firebase Cloud Messaging]
```

**Dependency rules:**

- Views talk only to their ViewModel. They never call services.
- ViewModels depend on service **protocols** ([§5.4](#54-service-protocols-app-target)) and on `OverlapCore`. They never import `FirebaseAuth`, `FirebaseFirestore`, or `EventKit`.
- Any logic that turns inputs into a result without I/O (for example, "which slots does this calendar event cover?") goes in `OverlapCore`, not in a ViewModel or service. [§5.2](#52-overlapcore-api) lists all of it. ViewModels only glue streams, services, and Core functions together.
- `OverlapCore` imports only the Swift standard library and `Foundation`.

**Dependency injection:** `OverlapApp` builds one `AppServices` value holding every service, and passes it down through the SwiftUI environment. With the launch argument `-useFakeServices`, it builds the fake (in-memory) services instead. The M1 mock-data screens and all UI tests use the fakes.

**Authentication startup (T-14):** Configure the default Firebase app once, before constructing the authentication service or `SessionStore`. The application delegate must not configure it again. `-useFakeServices` explicitly selects local authentication for tests. If the untracked `GoogleService-Info.plist` is absent, the app can open the sign-in screen, but real sign-in and sign-up return an unavailable error; they must not crash or silently create local accounts. Auth state streams emit the current user and release their listeners when cancelled.

~~When an authenticated Firebase user has local sessions created by the earlier email-based account store, replace that user's matching host and participant IDs with the authenticated UID.~~ Removed in T-22 with the phone-only sessions ([§4.9](#49-replacing-the-m1-mock-sessions-m3)).

```swift
extension EnvironmentValues {
    @Entry var services: AppServices = .fake   // .fake builds the in-memory services; OverlapApp overrides it with .firebase
}
```

**Creating ViewModels:** the parent view reads `@Environment(\.services)` and `AppState`, and passes the services and the signed-in uid into the child's ViewModel initializer:

```swift
.navigationDestination(for: Route.self) { route in
    switch route {
    case .session(let id):
        SessionView(viewModel: SessionViewModel(sessionID: id, userID: appState.currentUserID!, services: services))
    // ...
    }
}

struct SessionView: View {
    @State private var viewModel: SessionViewModel
    init(viewModel: SessionViewModel) { _viewModel = State(initialValue: viewModel) }
    var body: some View { /* ... */ .task { await viewModel.start() } }
}
```

SwiftUI may call a ViewModel's `init` more than once and keep only the first instance. So **initializers only store their arguments**; all listening and loading happens in `start()`, called from `.task`.

```swift
struct AppServices {
    var auth: AuthService
    var sessions: SessionService
    var availability: AvailabilityService
    var calendar: CalendarService
    var drafts: DraftStore
    var connectivity: ConnectivityMonitor
}
```

**Concurrency:** the project uses Swift 6 language mode. Every ViewModel is a `@MainActor @Observable final class`. Service protocols are `Sendable`, and their methods are `async` or return `AsyncStream` / `AsyncThrowingStream`.
- **Firebase services:** the Firebase SDK types aren't `Sendable`. Declare each Firebase-backed service as `final class …: @unchecked Sendable`, with `@preconcurrency import FirebaseFirestore` (and `FirebaseAuth`).
- **Listener streams:** wrap each Firestore snapshot listener in an `AsyncThrowingStream`. Hold the `ListenerRegistration` in a small `final class ListenerBox: @unchecked Sendable`, and call `remove()` on it in `onTermination`.
- **Consuming streams:** `start()` consumes each stream in a child task of the view's `.task { }`, so SwiftUI cancels them when the view disappears.

## 2. UI

| Screen | Purpose | Acceptance Criteria Supported |
|--------|---------|-------------------------------|
| Login | Sign up or sign in with email and password | AC-01, AC-02 |
| Home | Start or join a session; see Upcoming Events | AC-03, AC-04, AC-12, AC-15 |
| Start Session | Name the event and choose its start date; then see the session code and send invites | AC-05, AC-06 |
| Join Session | Enter a session code | AC-07, AC-08 |
| Session | One screen for both hosts and participants: mark and confirm your availability, see combined counts and recommendations, import from calendar, pick or see the final time, add it to your calendar | AC-09 to AC-11, AC-13 to AC-15, AC-17 |
| Calendar **(proposed)** | Fourth tab: pick any day of any month and mark the hours you're free. Marks stay in memory until T-16; see [§2.5](#25-calendar-proposed) | UI for calendar (plan.md T-15); no AC yet |

> plan.md tasks T-10 and T-11 currently put a time grid on Start Session and on Join Session. In this design both screens lead to the **shared Session screen** instead, so the grid is built once. Update plan.md to match if the team agrees.

**Wireframes:** [docs/Wireframes.pdf](./docs/Wireframes.pdf)

### 2.1 Navigation

The root view switches on the auth state: `LoginView` when signed out, otherwise a `NavigationStack` rooted at `HomeView`. The stack's path is `AppState.path: [Route]`.

```swift
enum Route: Hashable {
    case startSession
    case joinSession(prefilledCode: String?)
    case session(id: String)
}
```

```mermaid
flowchart LR
    L[Login] -->|signed in| H[Home]
    H --> S[Start Session] -->|Open availability| G[Session]
    H --> J[Join Session] -->|valid code| G
    H -->|tap an upcoming event| G
    Link["Invite link overlap://join?code=…"] --> J
```

- **Views change the path, not ViewModels.** `AppState` has `func replaceTop(with route: Route)`, which replaces the last element of `path`.
  - **After creating a session**, tapping **Open Availability** calls `appState.replaceTop(with: .session(id: viewModel.createdSession!.id))`, so **Back** returns to Home.
  - **After a successful join**, `JoinSessionView` uses `.onChange(of: viewModel.joinedSessionID)` to call `replaceTop(with: .session(id:))` once it becomes non-nil.
- **Invite links:** the app registers the URL scheme `overlap` in Info.plist. `onOpenURL` passes the URL to `InviteLink.code(from:)` in `OverlapCore` ([§5.2](#52-overlapcore-api)), which returns the normalized code or `nil`. A `nil` result is ignored.
  - When signed in, it sets `path = [.joinSession(prefilledCode: code)]`.
  - When signed out, it stores the code in `AppState.pendingInviteCode`. After the next successful sign-in, it pushes `.joinSession(prefilledCode:)` and clears the pending code.
  - The Join screen does **not** submit automatically; the user taps **Join**.
- **Sign out** clears `path` and `pendingInviteCode`.

### 2.2 Screens

Every interactive element has the listed `accessibilityIdentifier`, so UI tests can find it. All user-facing text lives in `Resources/Localizable.xcstrings`.

#### Login (`LoginView`)

| Element | Identifier | Behavior |
|---------|------------|----------|
| Email field | `login.email` | `.textContentType(.username)`, `.keyboardType(.emailAddress)`, no autocapitalization |
| Password field | `login.password` | `SecureField`, `.textContentType(.password)`. Account creation uses `.newPassword` for strong-password suggestions. |
| **Sign In** button | `login.signIn` | Disabled while loading or when either field is empty |
| **Create account** button | `login.signUp` | Switches to account creation. While there, the primary button submits and the secondary button returns to sign-in. |
| Error text | `login.error` | Shown above the primary button when sign-in or account creation fails |

There is one form for both actions. On success, the root view switches to Home on its own, because it observes the auth state.

#### Home (`HomeView`)

| Element | Identifier | Behavior |
|---------|------------|----------|
| **Start Session** button | `home.start` | Pushes `.startSession` |
| **Join Session** button | `home.join` | Pushes `.joinSession(prefilledCode: nil)` |
| Upcoming Events list | `home.list` | One row per upcoming session (see below) |
| Row | `home.row.<sessionId>` | Pushes `.session(id:)` |
| Empty state | `home.empty` | Text: "No upcoming events yet. Start or join a session to find a time." |
| Offline banner | `home.offline` | Shown when `isOnline == false` (see [§4.6](#46-offline-and-persistence-ac-12-qr-04)) |
| **Sign Out** | `home.signOut` | Toolbar button. **As built (T-22):** Sign Out stays on the Account screen (Home's person button), as in M1; Home has no toolbar button. |

Each row shows:
- the event name;
- the date range, such as "Oct 28 – Nov 3";
- a "Host" label if the current user is the host;
- **if a final time is set**, "Final: Tue Oct 28, 3:00 PM" (AC-15).

**Filtering and sorting** use `SessionList.upcoming(_:now:)` from `OverlapCore`:
- **Upcoming** means `now` is before the end of `grid.lastDayInterval()`. Older sessions stay in Firestore but aren't listed (see [§7](#7-answers-to-specs-open-questions-proposed)).
- **Sort order:** by `grid.startDate` ascending, then by `createdAt` ascending.

**As built (T-22, Nov 19):** `SignedInTabs` owns one `HomeViewModel`, shared by Home (first three rows, **See all**) and the Sessions tab (every row), so there is one Firestore listener. `HomeViewModel` also exposes `isLoading` and `errorMessage` ("Couldn't load your sessions. Check your connection and try again.", `home.error`); a failed list doesn't hide Start or Join. Row dates come from `HomeRowText`, in the session's time zone. The Friends tab shows only its empty state, because its list came from the phone-only sessions.

#### Start Session (`StartSessionView`)

It has two phases on the same screen.

1. **Form.**

   | Element | Identifier | Behavior |
   |---------|------------|----------|
   | Event name field | `start.name` | Required. Trimmed, 1 to 60 characters. |
   | Start date picker | `start.date` | Date only. Default today; minimum today. |
   | **Create** button | `start.create` | Disabled while loading or while the name is invalid |
   | Error text | `start.error` | Shown below the button |

   - The grid uses the defaults in [§4.3](#43-grid-geometry): 7 days, 8:00 AM to 10:00 PM, 30-minute slots, in the device's current time zone.
   - **Create needs a connection** (see [§4.4](#44-flows)). When offline, it shows "Starting a session needs an internet connection."

2. **Created.** The form is replaced by the following elements.

   | Element | Identifier | Behavior |
   |---------|------------|----------|
   | Event name | — | Shown as the screen heading |
   | Session code | `start.code` | Large monospaced text, for example `K7MQ2X`. Its accessibility label spells the code character by character. |
   | **Send Invite** | `start.invite` | A `ShareLink` with the invite message below (AC-06) |
   | **Open Availability** | `start.open` | Navigates to the Session screen |

   The invite message comes from `InviteLink.message(eventName:code:)` in `OverlapCore`. It always contains the code as plain text, because `overlap://` links are often not tappable in other apps:

   ```
   Join "<event name>" on Overlap!
   Session code: <CODE>
   Or open: overlap://join?code=<CODE>
   ```

#### Join Session (`JoinSessionView`)

| Element | Identifier | Behavior |
|---------|------------|----------|
| Code field | `join.code` | Uppercased as typed; no autocorrect. Prefilled from an invite link. |
| **Join** button | `join.submit` | Disabled while loading or when the field is empty |
| Error text | `join.error` | Messages below |

| Case | Message |
|------|---------|
| Invalid or unknown code (AC-08) | "No session found with that code." |
| Offline | "You're offline. Connect to join a session." |
| Session already has 200 participants | "This session is full." |
| Anything else | "Something went wrong. Try again." |

On success, it navigates to the Session screen (AC-07). The flow is described in [§4.4](#44-flows).

#### Session (`SessionView`)

**Before the first data arrives**, the screen shows a `ProgressView` (`session.loading`). It switches to the full layout only once both the first session snapshot and the first availability snapshot have arrived, so the draft is never built from incomplete data.

**If the session can't be read** (Firestore permission denied, for example because the user isn't a participant), it shows "You don't have access to this session." (`session.noAccess`) with the normal **Back** button.

**Other errors** (for example a failed final-time update) show `errorMessage` as text under the header (`session.error`).

- **If loading fails for another reason** (offline with nothing cached, Firebase unavailable), `loadState` is `.failed` and `errorMessage` says "Couldn't load this session. Check your connection and try again." (T-21)
- **If the server rejects a Confirm,** the attempted selection stays as the draft (and is saved on the phone), and `errorMessage` says "Couldn't save your times. Your selection is kept on this phone; try Confirm again." (T-21)
- **If the user is signed out,** `errorMessage` says "You're signed out. Sign in again to continue." The strings are `session.error.*` keys in `Localizable.xcstrings`.

From top to bottom:

1. **Header.**
   - The event name, and "Host" if the current user is the host.
   - "N of M responded". N is the number of participants who have confirmed at least once; M is the number of participants.
   - If the session's time zone differs from the device's, a note: "Times are shown in Central Time (Chicago)". It uses the `TimeZone` localized name and the city from the IANA identifier.
   - The session code and a **Send Invite** share link (`session.code`, `session.invite`), so anyone in the session can invite more people after leaving Start Session. A **Home** toolbar button (`session.home`) clears the path. (T-22)
2. **Final-time banner** (`session.final`), shown only when `finalSlot` is set:
   - "Final time: Tue Oct 28, 3:00–3:30 PM"
   - an **Add to Calendar** button (`session.addToCalendar`), which opens Apple's event editor prefilled ([§4.4](#44-flows));
   - for the host, a hint that they can pick a different slot.
3. **Mode picker** (`session.mode`): a segmented `Picker` with **My Times** and **Group**. The starting mode is set once, when the first snapshots arrive: **Group** if the user already has an availability document, otherwise **My Times**. After that, the mode changes only when the user picks it, or after Confirm.
4. **Grid** (`session.grid`): see [§2.3](#23-availability-grid).
5. **Recommendations** (`session.recommendations`), in Group mode only (AC-13):
   - Up to three rows: "Tue Oct 28, 3:00 PM · 4/5 free", with identifiers `session.rec.0` to `session.rec.2`.
   - If fewer than two participants have confirmed: "Recommendations appear once at least two people have confirmed."
   - If two or more have confirmed but there are no results (every free slot is in the past): "No upcoming times work for anyone yet."
   - The host sees a **Pick** button on each row (`session.rec.<n>.pick`).
   - **As built (T-26):** the section is titled "Best times" and sits in the bottom bar in Group mode, above the status line, so it stays visible while the grid scrolls. A row reads "Tue, Nov 24, 3:00 PM · 4/5 free"; VoiceOver reads the full day and time ("Tuesday, November 24, 3:00 PM, 4 of 5 free"). The **Pick** button is implemented in the T-27 basic increment.
6. **Bottom bar** (My Times mode):
   - **Import from Calendar** (`session.import`), for AC-17.
   - **Confirm** (`session.confirm`), for AC-09. It is enabled when the draft differs from the last confirmed selection, or when the user has never confirmed (confirming an empty selection is allowed and means "I'm not free at any of these times").
   - A status line (`session.status`), from `SyncStatus.derive` in `OverlapCore`. It stays visible in Group mode too, so "Saved on this phone…" is still shown after Confirm switches modes (T-22). The first rule that matches wins:
     1. No availability document yet → "Not confirmed yet"
     2. Draft differs from the confirmed slots → "Unconfirmed changes"
     3. Own document `hasPendingWrites` → "Saved on this phone. It will sync when you're back online."
     4. Otherwise → "Saved"
7. **Offline banner** (`session.offline`): "You're offline. Your changes are saved on this phone."
8. **Calendar note** (`session.calendarNote`): if calendar access was denied, show "Calendar access is off. You can still mark your times by hand." as plain text, not an alert (AC-17 requires no error).

**As built (T-25a):** **Import from Calendar** is a secondary `ActionStyle` button above **Confirm** in the My Times bottom bar, with the calendar note just above it. The replace dialog is a system alert, "Replace your current selection with your calendar?", with **Replace** (`session.import.replace`) and **Keep My Selection** (`session.import.keep`).

**T-27 basic increment (Nov 19):** T-26 is merged. Implement host selection and shared display against the existing session service, with the system event editor as an independent increment. Notification implementation waits for the team choice in §4.5; calendar import remains T-25. Revalidate host identity, grid bounds and the current clock when the dialog is confirmed. Firebase listeners drive the displayed final time, including rollback after a rejected write.

**Picking a final time (host only, AC-15):** either tap **Pick** on a recommendation, or tap a cell in Group mode. Both set `pendingFinalSlot` and open a system confirmation alert (keeping an explicit Cancel action at compact sizes): "Set the final time to Tue Oct 28, 3:00–3:30 PM?", with **Set Final Time** and **Cancel**.
- The host can change the final time later the same way.
- Slots that have already started (`interval.start < now`) can't be picked; they are drawn dimmed in Group mode.
- Non-hosts' Group cells aren't tappable.

### 2.3 Availability Grid

**Layout (standard text sizes):**
- A `ScrollView([.horizontal, .vertical])` containing a SwiftUI `Grid` with `horizontalSpacing: 8` and `verticalSpacing: 8`.
- The first row is day headers ("Tue" over "28"). The first column is time labels ("8:00 AM"), shown for every slot.
  - **As built (T-22):** the time column is pinned outside the horizontal scroll, and the page scrolls vertically, so scrolling to today's column never hides the times. Rows and the time labels are a fixed 48 pt so they line up.
- Each cell is at least **48 × 48 pt** (QR-03).
- Seven 48 pt columns plus gaps and a time column are wider than an iPhone screen, so the grid **always scrolls horizontally**. The first time the screen opens, scroll so that today's column (or the first day) is visible.

**Layout (accessibility text sizes)**, when `dynamicTypeSize.isAccessibilitySize` is true, the grid becomes a **day list**:
- A row of day buttons that scrolls horizontally (`session.day.<dayIndex>`).
- Below it, a vertical list of that day's slots, one full-width row each: "3:00 PM", then "Available" or "Not available" in My Times mode, or "4 of 5 free" in Group mode.
- This keeps text unclipped and every action reachable (AC-16).

**Cells:**

| Mode | Look | Accessibility label | Tap |
|------|------|---------------------|-----|
| My Times, selected | Filled `SlotSelected` color with a `checkmark` SF Symbol | "Tuesday, October 28, 3:00 PM, available" plus the `.isSelected` trait | Toggle (AC-09) |
| My Times, not selected | `SlotEmpty` fill with a 1 pt `SlotBorder` outline; no symbol | "Tuesday, October 28, 3:00 PM, not available" | Toggle |
| Group | Count text "3/5"; fill color `Heat0` to `Heat4` from `HeatLevel.level(count:participantCount:)` in `OverlapCore` (0 → 0; 1–25% → 1; 26–50% → 2; 51–75% → 3; 76–100% → 4) | "Tuesday, October 28, 3:00 PM, 3 of 5 free" | Host: pick the final time; others: none |
| Group, final slot | Same, with a 3 pt `FinalBorder` outline and a `star.fill` symbol | Adds ", final time" | Same |

The cell identifier is `session.cell.<slotIndex>`. My Times cells also carry the hint "Double-tap to toggle".

**Performance:** a non-lazy `Grid` is fine for the default 196 cells. If the UI later offers larger grids (up to 1,344 cells), switch to `LazyVGrid` or `LazyHGrid`.

**Color and contrast (QR-01, AC-16):**
- Every state shows a symbol or text as well as color, so the grid works in grayscale.
- Colors are named colors in `Assets.xcassets`, each with **Any, Dark, and High Contrast** variants.
- Text on each fill must reach **4.5:1 contrast**. Check every color pair with Xcode's Accessibility Inspector before merging.
- Use the system's `.primary` text color unless the pair fails the check.
- **As built (T-29):** secondary text (subtitles, notes, time labels) uses the named color `SecondaryText` (`Palette.secondaryInk`), not the system `.secondary` style, which is only about 3.4:1 on white. `SecondaryText` is at least 5.7:1 on the page and card backgrounds in every appearance. `ColorContrastTests` checks every text and fill pair above in light, dark, and both Increase Contrast variants.

#### Accessibility rules for every screen (T-29)

These apply to every screen, not only the grid (AC-16, QR-01 to QR-03).

- **Touch targets.** Every button and link drawn by the app is at least 48 × 48 pt (`tapTarget()` in `Components.swift`), including text buttons such as **See all**, **Add to Calendar**, **Invite**, and **Pick**. The Session screen's **My Times** and **Group** are two 48 pt buttons (`session.mode.mine`, `session.mode.group`) instead of the system segmented control, which is about 32 pt tall. Tapping anywhere in a text field's 54 pt box focuses the field. Navigation and tab bar buttons, and the compact date picker on Start Session, are Apple's own controls and keep their system size.
- **Disabled buttons.** `ActionStyle` draws every disabled action the same way: a gray card, a dashed border, and `SecondaryText`. Fading with `.opacity` is not used, because it drops the text below 4.5:1.
- **Started and past slots.** In Group mode, a slot that has already started fades only its fill and shows a `clock` symbol; its text and VoiceOver label add "already started" (QR-01). On the Calendar tab, past rows are plain text with the clock and "Past", not disabled buttons, so they keep full contrast.
- **Session screen at accessibility text sizes.** The whole screen (header, mode buttons, day list, and bottom bar) scrolls as one page, so the header and bottom bar can't cover the slots. The code and **Invite** stack instead of sharing a row.
- **Rows that wrap.** Headers and legends that put several items in a row switch to a column from the xxLarge text size up (`AdaptiveStack`, or a `dynamicTypeSize` check). `ViewThatFits` is avoided for this, because Xcode's audit found that its text doesn't scale fully.
- **Decorative images** next to a text label are hidden from VoiceOver, so a button reads "Help", not "Question mark, Help".
- **Automated check.** `AccessibilityAuditUITests` visits every screen at the default size, the largest accessibility size, and in dark mode, runs Xcode's accessibility audit, checks the 48 pt rule and the 8 pt gap between app buttons (grid cells included; buttons partly under a bar are skipped until scrolled into view), and checks that tapping a text field's box focuses it. Each test sets the app's Appearance setting with a launch argument, so one test's Dark doesn't carry into the next. Contrast is audited on its own, and a contrast result is ignored only when its element overlaps a navigation bar, the tab bar, or the Session screen's bottom bar (`session.bottomBar`), or runs off the screen: that content is covered, not low contrast, and is checked once it scrolls into view. The rest of the audit ignores three kinds of results, each explained in the test: the 44 pt hit-region rule (replaced by the 48 pt check), email addresses flagged as unreadable labels, and text hidden on purpose because each slot already says it. VoiceOver and grayscale walk-throughs stay manual; results are in [TESTING.md](./docs/TESTING.md).

### 2.4 App Icon

| Item | Detail |
|------|--------|
| Concept | The icon depicts individuals being able to use a calendar together each with different times and colors, this fits the theme of mutual colaboration which is the point of the app|
| Colors | The primary colors would be white for the background, black for text/calendar structure, and blue and green for users, highlighting, or other miscellaneous purposes. |
| Source files | `docs/assets/icon/Team_Calendar_Icon.png` (1254 × 1254); existing 1024 × 1024 export: `docs/assets/icon/XCodeIcon.png` |
| 512 × 512 PNG | `docs/assets/icon/icon.png` |
| Generated resources | `code/Overlap/Resources/Assets.xcassets/AppIcon.appiconset` (opaque 1024 × 1024 export on white; Xcode generates device sizes). `AppLogo.imageset` uses the original transparent export on sign-in. Both retain the documented blue/green calendar artwork. |

### 2.5 Calendar (proposed)

**(proposed)** until the team answers decision D2 in [the T-15 plan](./docs/plans/t-15-calendar-interface.md) §5.3. The full layout, accessibility, and clock rules are in that plan's §4.4 to §4.6.

- **Navigation.** A fourth tab, "Calendar" (`calendar.badge.checkmark`), with `.tag(3)`. No new `Route`.
- **Layout, top to bottom:**
  - The month title, with Previous, Next, and Today buttons of at least 48 × 48 pt.
  - A month grid whose weeks start on the region's first weekday, when 384 pt plus 3 pt insets fit across the screen (390 pt and wider). Otherwise, and at accessibility text sizes, a strip of day chips. Tapping a day only selects it; it never marks.
  - A Free / Not free legend, then a notice that marks aren't saved yet.
  - The selected day's heading.
  - Hourly rows, 9 AM through 8 PM starts, reading Free, Not free, or Past. Past rows are disabled.
  - A **Select all of Sun** / **Clear Sun** button that changes only rows that haven't started.
- **Dates.** Every date shown is Gregorian and comes from `CalendarDate` in `OverlapCore` ([§5.2](#52-overlapcore-api)). The screen refreshes its clock every minute, on significant time changes, on returning to the foreground, and on time zone changes.
- **Strings.** The screen's text comes from `Resources/Localizable.xcstrings`, under `calendar.*` keys.
- **Saving (T-17).** Marks are saved to Firestore as they're toggled ([§4.8](#48-calendar-availability-t-17-m2)). The notice under the legend shows the save status instead of "not saved yet": loading, saved, saved on this phone (pending), or couldn't save. A **Compare with others** button (`calendar.compare`) under the header pushes `Route.compare`.

### 2.6 Compare (T-17, M2 demo)

Shows when the people you pick are free at the same time, built from availability saved by several accounts. It's the M2 stand-in for the Session screen's Group mode: no sessions or invites.

- **Navigation.** `Route.compare`, pushed from the Calendar tab.
- **Layout, top to bottom:**
  - A heading and one sentence saying that only emails and free times are shared.
  - **People** (`compare.people`): one row per account that has saved availability, at least 48 pt tall, with a checkbox symbol and the email; your own row reads "You". Rows for accounts with no marks add "No times marked yet". Tapping a row adds or removes that person (`compare.person.<uid>`). On first load, everyone is selected.
  - A legend: **Everyone free**, **Some free**, **No one free**.
  - The same month header, month grid or day strip as the Calendar tab. A day's dot means at least one hour when everyone selected is free.
  - The selected day's heading, then one row per hour (9 AM to 8 PM starts, as on the Calendar tab), identifier `compare.slot.<minuteOfDay>`.
- **Rows.** Each row shows the time, "2 of 3 free", and who is free. The level comes from `AvailabilityComparison.level` in `OverlapCore`:

  | Level | When | Look (never color alone) |
  |-------|------|--------------------------|
  | Full | Everyone selected is free | `checkmark.circle.fill`, "Everyone free", strong fill, 2.5 pt solid border |
  | Partial | Some are free | `circle.lefthalf.filled`, "N of M free", light fill, 1.5 pt dashed border |
  | None | No one is free | `circle`, "No one free", no fill, 1 pt border |

  Past hours are dimmed and say "Past", but keep their counts.
- **States.**
  - Loading: a `ProgressView` with "Loading saved availability…" (`compare.loading`).
  - Error: "Couldn't load availability. Check your connection and try again." with a **Try Again** button (`compare.retry`).
  - Nobody has saved availability: "No one has saved availability yet. Mark your free times on the Calendar tab first."
  - Nobody selected: "Pick at least one person to compare." The rows then all read "No one free".
  - A selected person with no marks on any day: a note under People saying they count as not free.

## 3. State

`AppState` (`@MainActor @Observable`) holds app-wide state: `currentUserID: String?`, `path: [Route]`, and `pendingInviteCode: String?`, plus `replaceTop(with:)`. It listens to `auth.authStateChanges()` for its whole lifetime.

Each ViewModel gets `services` in its initializer. Those used inside the signed-in stack also get `userID: String`, taken from `AppState.currentUserID` (never nil there).

Each screen has one ViewModel, created by its view with the services from the environment.

| ViewModel | UI State It Exposes | Events It Handles |
|-----------|---------------------|-------------------|
| `LoginViewModel` | `email`, `password`, `isLoading`, `errorMessage` | `signInTapped()`, `signUpTapped()` |
| `HomeViewModel` | `sessions: [Session]` (upcoming only, sorted), `isOnline`, `currentUserID` | `start()` (begins listening), `signOutTapped()` |
| `StartSessionViewModel` | `name`, `startDate: Date`, `isLoading`, `errorMessage`, `createdSession: Session?`, `inviteMessage: String` | `createTapped()` |
| `JoinSessionViewModel` | `code`, `isLoading`, `errorMessage`, `joinedSessionID: String?` | `joinTapped()` |
| `CalendarViewModel` **(proposed)** | `displayedMonth`, `selectedDay`, `today`, `timeZone`, `rows: [SlotRow]`, `bulkAction`, `badge(for:)` | `showPreviousMonth()`, `showNextMonth()`, `showToday()`, `select(day:)`, `toggle(minuteOfDay:)`, `performBulkAction()`, `updateClock(now:timeZone:)` |
| `CompareViewModel` (T-17) | `loadState: .loading \| .loaded \| .failed`, `people: [ComparePerson]`, `selectedIDs: [String]`, `displayedMonth`, `selectedDay`, `today`, `timeZone`, `rows: [CompareRow]`, `unmarkedSelection: [ComparePerson]`, `badge(for:)` | `start()`, `retryTapped()`, `toggle(personID:)`, `select(day:)`, `showPreviousMonth()`, `showNextMonth()`, `showToday()`, `updateClock(now:timeZone:)` |
| `SessionViewModel` | `loadState: .loading \| .loaded \| .noAccess \| .failed`, `session: Session?`, `isHost`, `mode: Mode` (settable by the mode picker), `draft: Set<Int>`, `confirmed: Set<Int>?`, `syncStatus: SyncStatus`, `canConfirm`, `group: GroupAvailability`, `recommendations: [Recommendation]`, `isOnline`, `calendarAccessDenied`, `pendingImport: Set<Int>?`, `pendingFinalSlot: Int?`, `errorMessage` | `start()`, `cellTapped(slot:)`, `confirmTapped()`, `importTapped()`, `confirmImportReplace()`, `cancelImportReplace()`, `pickTapped(slot:)`, `confirmFinalSlot()`, `cancelFinalSlot()` |

`enum Mode { case mine, group }` lives in the app target. `SyncStatus` lives in `OverlapCore` ([§5.2](#52-overlapcore-api)).

**`SessionViewModel` behavior:**

> **Built in T-21 (Nov 18):** listening, loading, toggling, confirming, live group counts, sync status, and errors, with ViewModel tests in `code/OverlapTests/SessionViewModelTests.swift`. **T-26 (Nov 19)** added `recommendations`. **T-27 basic (Nov 19, pending review)** adds host picking, a shared final-time banner and the Apple event editor. **T-25a (Nov 29)** adds calendar import and `.calendar` as the confirm source (`code/OverlapTests/SessionImportTests.swift`). `Mode` is nested as `SessionViewModel.Mode`.
>
> `init` takes an optional `now: @Sendable () -> Date` (default: the current time), used only to skip past slots in recommendations, so tests can fix the clock. Recommendations are recomputed with every session or availability update, not on a timer, so a slot that starts while the screen is open stays listed until the next update.
- **Listening.** `start()` subscribes to `sessions.session(id:)`, `availability.availability(sessionID:)`, and `connectivity.updates()`. On every update, it recomputes `group` with `GroupAvailability.combine` and `recommendations` with `Recommender.recommend` (from `OverlapCore`).
- **Loading.** `loadState` stays `.loading` until both the first session value and the first availability snapshot have arrived. Then:
  - `confirmed` is set from the user's own availability document, if there is one.
  - `draft` is set to `drafts.load(...)` if a saved draft exists; otherwise to the confirmed slots; otherwise to empty.
  - `mode` is set as described in [§2.2](#22-screens).

  A permission-denied error from the session stream sets `.noAccess`.
- **Later changes to your own document** (for example, a confirm from your other device): update `confirmed`. If the draft equaled the *old* confirmed slots (no unconfirmed changes), set `draft` to the new confirmed slots too; otherwise leave the draft alone.
- **Toggling.** `cellTapped(slot:)`, in My Times mode, toggles the slot in `draft` and immediately calls `drafts.save(...)`. Unconfirmed toggles then survive a force-quit or going offline (QR-04).
- **Confirming.** `confirmTapped()` calls `availability.confirm(...)`, then `drafts.clear(...)`, then sets `mode = .group`. It also sets `confirmed` to the draft right away, so the status doesn't flash "Unconfirmed changes" before the listener reports the cached write. If `confirm` throws, or its `onError` reports a server rejection, the attempted selection is kept as the draft and saved with `drafts.save(...)`.
  - `source` is `.calendar` if an import was applied since the last confirm, even if the user edited cells afterwards; otherwise `.manual`.
  - It does **not** wait for the server; see [§4.6](#46-offline-and-persistence-ac-12-qr-04).
- **Importing.** `importTapped()` runs the import flow ([§4.4](#44-flows)).
  - If the draft is empty, it applies the result directly.
  - Otherwise it stores the result in `pendingImport`, which shows the replace dialog. `confirmImportReplace()` applies `pendingImport`; `cancelImportReplace()` clears it.
  - **As built (T-25a):** `importTapped()` is `async` and runs only when loaded and in My Times. `isImporting` disables the button while it runs. An applied import is saved with `drafts.save(...)` like any toggle. If reading the calendar throws, `errorMessage` is "Couldn't read your calendar. You can still mark your times by hand." (`session.import.error`) and the draft is unchanged. A later successful access request clears `calendarAccessDenied`. The "imported since the last confirm" flag lives in memory only, so after a relaunch the next Confirm is `.manual` even if the restored draft came from an import.
- **Picking the final time.** `pickTapped(slot:)` works only for the host and for slots that haven't started; it sets `pendingFinalSlot`. `confirmFinalSlot()` calls `sessions.setFinalSlot(...)` and clears `pendingFinalSlot`.
- **Status.** `syncStatus` comes from `SyncStatus.derive(hasConfirmed:draft:confirmed:hasPendingWrites:)`.

## 4. Storage and Data

### 4.1 Firestore schema

Every model below is a `Codable` struct in `OverlapCore` and is written with the Firestore Swift `Codable` support (`setData(from:)`, `data(as:)`). Each document stores its own ID as a field, so `OverlapCore` doesn't need Firebase's `@DocumentID`. `Date` fields are stored as Firestore timestamps.

| Collection Path | Document ID | Fields | Written By |
|-----------------|-------------|--------|------------|
| `users/{uid}` | Firebase Auth uid | `email: String`, `createdAt: Date`, `fcmTokens: [String]` (only with notification option A) | The user, at sign-up and when the FCM token changes |
| `sessions/{sessionId}` | Auto-generated | `id: String` (same as the document ID), `name: String`, `code: String`, `hostId: String`, `participantIds: [String]` (includes the host), `grid: GridSpec` (map), `createdAt: Date`, `finalSlot: Int?`, `finalizedAt: Date?` | Host creates; joiners add themselves; host sets `finalSlot` |
| `sessions/{sessionId}/availability/{uid}` | The participant's uid | `userId: String`, `slots: [Int]` (sorted, unique **free** slot indices), `confirmedAt: Date`, `source: "manual" \| "calendar"` | Each participant, for their own document only |
| `sessionCodes/{code}` | The 6-character code | `sessionId: String` | Host, in the same transaction that creates the session |
| `availability/{uid}` **(M2, T-17)** | Firebase Auth uid | `userId: String`, `email: String`, `timeZoneID: String`, `days: { "yyyy-MM-dd": [Int] }`, `updatedAt: Date` | The user, whenever they toggle a time on the Calendar tab. See [§4.8](#48-calendar-availability-t-17-m2). |

**Meaning of the availability fields:**
- **A document exists only after the user's first Confirm.** "Confirmed participants" (AC-10, AC-13) means participants who have an availability document.
- **`slots` always lists the times the user is free.** Calendar import works out busy times on the device and turns them into free slots before anything is saved ([§4.4](#44-flows)). Busy times and event details are never uploaded (AC-14).
  - **Rules check (T-25a):** `hasOnly` on the four fields rejects any extra field, such as titles, locations, notes, busy slots, or events, on create and on merge; see the "Calendar import uploads only free slots" tests. Rules can't check the type of each list element, so the app is what keeps `slots` to integers.

```swift
// OverlapCore/Sources/OverlapCore/Models
public struct Session: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var code: String
    public var hostId: String
    public var participantIds: [String]
    public var grid: GridSpec
    public var createdAt: Date
    public var finalSlot: Int?
    public var finalizedAt: Date?
}

public struct Availability: Codable, Equatable, Sendable {
    public enum Source: String, Codable, Sendable { case manual, calendar }
    public var userId: String
    public var slots: [Int]
    public var confirmedAt: Date
    public var source: Source
}
```

### 4.2 Security rules (`code/firebase/firestore.rules`)

> **Current implementation (T-19, merged Nov 12):** `users`, private root `availability`, `sessions`, and `sessionCodes` have rules. T-21 added the `sessions/{sessionId}/availability/{userId}` subcollection rules (branch `feature/T-21-session-availability`), so the block below now matches the rules file; T-21 also requires all four fields (`hasAll`), not only allows them. A project administrator deployed the reviewed rules on Nov 18 with Kush's approval. On Nov 19, the published `overlap-b7f52` ruleset was read back and exactly matched main; all 56 emulator tests also passed. T-23 still owns the reviewed manual deployment job ([§5.6](#56-continuous-integration-and-deployment-t-23-m3)).
>
> **The `availability/{uid}` block in [§4.8](#48-calendar-availability-t-17-m2) stays in M3**, next to the session rules. It isn't repeated in the block below.

```
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    function signedIn() { return request.auth != null; }
    function me() { return request.auth.uid; }
    function sessionDoc(id) { return get(/databases/$(db)/documents/sessions/$(id)).data; }

    match /users/{userId} {
      allow read, write: if signedIn() && me() == userId;
    }

    match /sessionCodes/{code} {
      allow get: if signedIn();                 // look up one code (join)
      allow list: if false;                     // no browsing codes
      allow create: if signedIn()
        && request.resource.data.keys().hasOnly(['sessionId'])
        && getAfter(/databases/$(db)/documents/sessions/$(request.resource.data.sessionId)).data.hostId == me()
        && getAfter(/databases/$(db)/documents/sessions/$(request.resource.data.sessionId)).data.code == code;
      allow update, delete: if false;
    }

    match /sessions/{sessionId} {
      allow read: if signedIn() && me() in resource.data.participantIds;

      function validGrid(g) {
        return g.keys().hasOnly(['timeZoneID', 'startDate', 'dayCount', 'dayStartMinute', 'dayEndMinute', 'slotMinutes'])
          && g.timeZoneID is string && g.timeZoneID.size() > 0 && g.timeZoneID.size() <= 64
          && g.startDate is string && g.startDate.matches('^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$')
          && g.dayCount is int && g.dayCount >= 1 && g.dayCount <= 14
          && g.slotMinutes in [15, 30, 60]
          && g.dayStartMinute is int && g.dayEndMinute is int
          && g.dayStartMinute >= 240 && g.dayStartMinute < g.dayEndMinute && g.dayEndMinute <= 1440
          && (g.dayEndMinute - g.dayStartMinute) % g.slotMinutes == 0;
      }

      allow create: if signedIn()
        && request.resource.data.keys().hasOnly(['id', 'name', 'code', 'hostId', 'participantIds', 'grid', 'createdAt'])
        && request.resource.data.id == sessionId
        && request.resource.data.hostId == me()
        && request.resource.data.participantIds == [me()]
        && request.resource.data.name is string
        && request.resource.data.name.size() >= 1
        && request.resource.data.name.size() <= 60
        && request.resource.data.code is string
        && request.resource.data.code.matches('^[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{6}$')
        && getAfter(/databases/$(db)/documents/sessionCodes/$(request.resource.data.code)).data.sessionId == sessionId
        && request.resource.data.createdAt is timestamp
        && validGrid(request.resource.data.grid);

      allow update: if signedIn() && (
        // Join: the only change is adding yourself to participantIds.
        (request.resource.data.diff(resource.data).affectedKeys().hasOnly(['participantIds'])
          && request.resource.data.participantIds.toSet()
               == resource.data.participantIds.toSet().union([me()].toSet())
          && request.resource.data.participantIds.size()
               == request.resource.data.participantIds.toSet().size()   // no duplicates
          && request.resource.data.participantIds.size() <= 200)
        ||
        // Host picks or changes the final time.
        (resource.data.hostId == me()
          && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['finalSlot', 'finalizedAt'])
          && request.resource.data.finalSlot is int
          && request.resource.data.finalSlot >= 0
          // finalSlot < slotCount, written with multiplication only:
          && request.resource.data.finalSlot * resource.data.grid.slotMinutes
               < (resource.data.grid.dayEndMinute - resource.data.grid.dayStartMinute) * resource.data.grid.dayCount
          && request.resource.data.finalizedAt == request.time)
      );

      allow delete: if false;

      match /availability/{userId} {
        allow read: if signedIn() && me() in sessionDoc(sessionId).participantIds;
        allow create, update: if signedIn()
          && me() == userId
          && me() in sessionDoc(sessionId).participantIds
          && request.resource.data.keys().hasOnly(['userId', 'slots', 'confirmedAt', 'source'])
          && request.resource.data.keys().hasAll(['userId', 'slots', 'confirmedAt', 'source'])
          && request.resource.data.userId == me()
          && request.resource.data.slots is list
          && request.resource.data.slots.size() <= 1344   // 14 days × 96 fifteen-minute slots
          && request.resource.data.confirmedAt is timestamp
          && request.resource.data.source in ['manual', 'calendar'];
        allow delete: if false;
      }
    }
  }
}
```

**Notes:**
- A joiner can't read a session before joining, so joining is a blind `updateData(["participantIds": FieldValue.arrayUnion([uid])])` followed by a read. Joining twice is allowed and changes nothing.
- **Joining by session ID.** Anyone who knows a session's document ID can join it, not only people with the code. Document IDs are 20 random characters and are never shown in the UI, so this is accepted.
- **What the rules don't check.** Rules can't loop over a list, so the type and range of each entry in `slots` aren't checked. `GroupAvailability.combine` ignores bad entries instead.
- **Nil optionals.** The synthesized `Codable` encoder leaves out `nil` optionals, so a new session has no `finalSlot` or `finalizedAt` key, which matches the create rule's `hasOnly` list.
- The Home list query is `sessions.whereField("participantIds", arrayContains: uid)`. The read rule allows it because every result contains the user. Sort on the client, so no composite index is needed.

**T-19 consistency review (Nov 12):** Session creation must verify the reverse code mapping with
`getAfter(sessionCodes/{code}).data.sessionId == sessionId`, so a session cannot be created without
its matching code. Codes follow `SessionCode.alphabet`. Grid rules check date shape and bounded
zone strings; `GridSpec.isValid` checks actual dates and time zones on the client. `SessionList`
skips invalid grids before calling geometry methods that require a valid grid, preventing malformed
or legacy records from crashing the Home list.

### 4.3 Grid geometry

A session's grid is defined by `GridSpec`, stored as the `grid` map on the session.

```swift
public struct GridSpec: Codable, Equatable, Sendable {
    public var timeZoneID: String   // IANA ID of the host's device when the session was created, e.g. "America/Chicago"
    public var startDate: String    // "yyyy-MM-dd", a calendar day in timeZoneID
    public var dayCount: Int        // 1...14; default 7
    public var dayStartMinute: Int  // minutes after midnight; default 480 (8:00 AM)
    public var dayEndMinute: Int    // exclusive; default 1320 (10:00 PM)
    public var slotMinutes: Int     // 15, 30, or 60; default 30

    public var slotsPerDay: Int { (dayEndMinute - dayStartMinute) / slotMinutes }   // default 28
    public var slotCount: Int { dayCount * slotsPerDay }                            // default 196
    public var isValid: Bool  // slotMinutes in [15, 30, 60]; 240 <= start < end <= 1440; (end - start) % slotMinutes == 0;
                              // 1...14 days; startDate parses as yyyy-MM-dd; TimeZone(identifier:) is non-nil

    public init(timeZoneID: String, startDate: String, dayCount: Int = 7,
                dayStartMinute: Int = 480, dayEndMinute: Int = 1320, slotMinutes: Int = 30)

    /// The grid used by Start Session: defaults, starting on the calendar day of `startDay` in `timeZone`.
    public static func standard(startDay: Date, timeZone: TimeZone) -> GridSpec
    /// Formats a date as "yyyy-MM-dd" in the given time zone (Gregorian calendar, POSIX locale).
    public static func dayString(_ date: Date, in timeZone: TimeZone) -> String

    public func slotIndex(day: Int, slotOfDay: Int) -> Int    // day * slotsPerDay + slotOfDay
    public func position(of slot: Int) -> (day: Int, slotOfDay: Int)
    public func interval(of slot: Int) -> DateInterval
    public func slots(overlapping interval: DateInterval) -> [Int]
    public func fullInterval() -> DateInterval                 // start of slot 0 to end of the last slot; used for calendar import
    public func lastDayInterval() -> DateInterval              // the whole last calendar day in timeZoneID; used for "upcoming" filtering
}
```

**Rules:**
- **Preconditions.** Every method except `isValid` and the initializer requires `isValid == true`. Methods that take a slot also require it to be in `0 ..< slotCount`. Breaking either is a programmer error (`precondition`).
  - Specs read from Firestore were checked by the security rules, and the app only creates `standard(...)` specs.
- **DST.** `dayStartMinute >= 240` (4:00 AM) keeps every slot clear of the 2:00 AM DST change, so no slot ever has a wall-clock time that doesn't exist.
- **Slot numbering.** Slots are numbered `0 ..< slotCount`, day by day, then by time within the day. Slot `0` is `startDate` at `dayStartMinute`.
- **Wall-clock times.** `interval(of:)` uses `Calendar(identifier: .gregorian)` with `timeZone = TimeZone(identifier: timeZoneID)`. For each slot, it builds the start date from `DateComponents(year:month:day:hour:minute:)`: the date is `startDate` plus `day` days, and the time is `dayStartMinute + slotOfDay * slotMinutes`. The end is the start plus `slotMinutes` minutes.
  - Building times from wall-clock components keeps every slot at the same clock time on DST-change days.
  - The default 8 AM to 10 PM window never covers the 2 AM DST switch.
- **Overlap test.** A slot overlaps an interval when `slotStart < interval.end && interval.start < slotEnd`. `slots(overlapping:)` returns matching slots in ascending order.
- **Time zones.** Everyone sees the grid in the session's time zone. Slots are absolute times, so participants in other time zones still compare correctly; they just read the labels in the host's zone, with the note from [§2.2](#22-screens).

### 4.4 Flows

**Sign up and sign in (AC-01 to AC-03):**
- **Firebase Auth email/password** keeps the user signed in across launches. AC-03 (the same sessions on a second device) follows from storing everything in Firestore under the user's uid.
- **Sign up** calls `createUser`, then writes `users/{uid}` with `email` and `createdAt`.
- **Error messages** come from mapping `AuthErrorCode`:

  | Error code | Message |
  |------------|---------|
  | `invalidCredential`, `wrongPassword`, `userNotFound` | "Email or password is incorrect." |
  | `emailAlreadyInUse` | "An account with this email already exists." |
  | `weakPassword` | "Password must be at least 6 characters." |
  | `invalidEmail` | "Enter a valid email address." |
  | `networkError` | "You're offline. Connect to sign in." |
  | Anything else | "Something went wrong. Try again." |

**Create a session (AC-05):** this runs in a Firestore **transaction**, so it needs a connection. `StartSessionViewModel` checks `connectivity.isOnline` first and shows the offline message if it's false.
1. Generate a code with `SessionCode.generate()`.
2. Read `sessionCodes/{code}`. If it exists, generate another code and retry, up to 5 attempts. If all 5 are taken, throw `SessionError.codeGenerationFailed` ("Something went wrong. Try again.").
3. Create a new document reference in `sessions`. Write the `Session` with:
   - `participantIds = [uid]`;
   - `finalSlot = nil`;
   - `createdAt = Date()` (the client clock, which is fine for sorting);
   - `grid = GridSpec.standard(startDay: chosenDate, timeZone: .current)`.
4. Write `sessionCodes/{code}` with `{ sessionId }`.
5. After the transaction succeeds, opening the new session requests push permission if needed.

**Join a session (AC-07, AC-08):**
1. `JoinSessionViewModel` calls `SessionCode.normalize(input)`, which uppercases the input and removes spaces and dashes. If it returns `nil`, show "No session found with that code." without a network call. Only normalized codes are passed to the service.
2. If offline, show the offline join error.
3. `sessions.joinSession(code:)` gets `sessionCodes/{code}` with `source: .server`. If it doesn't exist, it throws `SessionError.notFound`.
4. It calls `updateData(["participantIds": FieldValue.arrayUnion([uid])])` on `sessions/{sessionId}`. If that fails with permission denied, it throws `SessionError.full`. The code lookup already proved the session exists, so the 200-participant limit is the only rule a valid join can break.
5. It reads `sessions/{sessionId}` and returns the `Session`. The ViewModel sets `joinedSessionID`, and the view navigates ([§2.1](#21-navigation)).
6. Opening the joined session requests push permission if needed.

**Mark and confirm (AC-09 to AC-11):**
- Toggles change only the local draft ([§3](#3-state)).
- **Confirm** calls `setData(from: Availability)` on `sessions/{id}/availability/{uid}`, with `slots` sorted and de-duplicated and `confirmedAt = Date()`.
- Every open Session screen listens to the `availability` subcollection. Firestore delivers changes to other devices in about a second, well within AC-11's 5 seconds.

**Import from calendar (AC-14, AC-17):**
1. `calendar.requestReadAccess()` calls `EKEventStore.requestFullAccessToEvents()`. If it's denied, set `calendarAccessDenied = true` and stop. Hand marking keeps working.
2. `calendar.busyIntervals(in: grid.fullInterval())` fetches events from all calendars and keeps only events that:
   - are not all-day;
   - have `availability != .free`;
   - have `status != .canceled`;
   - are not declined by the user, according to the current user's `EKParticipant.participantStatus`.

   It returns only `DateInterval`s: no titles, locations, or notes ever leave the service.

   **As built (T-25a):** `EventKitCalendarService` in `Services/Device`. The keep-or-skip rule is the static `isBusy(isAllDay:availability:status:currentUserStatus:)`, unit-tested in `EventKitCalendarServiceTests`. Availability `.notSupported` (calendars without free/busy) counts as busy. Events whose end isn't after their start are skipped. `busyIntervals` throws `CalendarAccessError.denied` without full access. `FakeCalendarService` grants access and has one busy hour at the start of the requested interval; Debug UI tests pass `-fakeCalendarDenied` with `-uiTestSession` to make it refuse. The usage text is `NSCalendarsFullAccessUsageDescription` in `Overlap/Resources/Info.plist`.
3. `BusySlots.freeSlots(busy: intervals, grid:)` from `OverlapCore` returns all slots minus the ones that overlap any busy interval.
4. If the draft isn't empty, confirm first: "Replace your current selection with your calendar?" Then set `draft` to the result and mark the source as `.calendar`. Nothing is uploaded until the user taps **Confirm**.

> **Resolved (T-25a, Nov 29):** spec.md AC-17 now says that every slot that isn't busy is pre-marked as available, matching this flow.

**Pick the final time (AC-15):** the host calls `sessions.setFinalSlot(sessionID:slot:onError:)`, which runs `updateData(["finalSlot": slot, "finalizedAt": FieldValue.serverTimestamp()])` **without awaiting its completion**, like Confirm. Offline, the change is queued and sent on reconnect. If the server later rejects the write, the completion handler sets `errorMessage` through a callback on the main actor. Every device sees the change through its listeners. The Home row and the Session banner show the time, and notifications go out as described in [§4.5](#45-notifications-ac-15).

**Add to Calendar:** this button is shown only when `finalSlot` is set. It presents `EKEventEditViewController` through a `UIViewControllerRepresentable`, with a new `EKEvent`:
- `title`: the session name;
- `startDate` and `endDate`: from `grid.interval(of: finalSlot)`;
- `notes`: "Scheduled with Overlap".

On iOS 17 and later, Apple's event editor runs outside the app and needs **no calendar permission**. Calendar import still needs full access. The T-27 editor uses an immutable, validated snapshot of the final interval and session time zone. Opening or cancelling it does not save an event. This implementation follows [Apple’s EventKit access guidance](https://developer.apple.com/documentation/eventkit/accessing-calendar-using-eventkit-and-eventkitui).

### 4.5 Notifications (AC-15)

T-33 implements FCM push for the remaining T-27 checkbox in GitLab #23. On the first successful create or join, the app requests notification permission. On later launches it re-registers when permission is already granted. APNs and FCM token refreshes update a private registration document at `users/{uid}/pushDevices/{installationID}`. On sign-out the app attempts to remove the device registration. A later registration replaces the current account’s stored token for this installation. Firestore rules restrict registrations to their account owner.

A second-generation Firestore function runs when `finalSlot` changes to a valid value. It reads only the participant registrations, excluding the host, and removes expired tokens reported by FCM without deleting a newer concurrent registration. It checks the current session before sending to suppress obsolete updates. The notification shows the meeting name and selected wall time. On sign-out the app unregisters from APNs and clears delivered alerts. Before enabling notifications for a different account, it rotates the FCM token so a stale registration cannot route alerts to that account. APNs collapse IDs group repeat deliveries for the same session.

FCM delivery requires Firebase Blaze, the matching APNs credential in Firebase, and signing with the Push Notifications capability. The local emulator cannot verify APNs delivery.

### 4.6 Offline and persistence (AC-12, QR-04)

- **Cache.** Firestore's persistent cache is turned on at launch (`settings.cacheSettings = PersistentCacheSettings()`). Sessions and availability are shown from the cache after a relaunch, even offline (AC-12). **As built (T-22):** set in `AppDelegate.configureFirebaseIfAvailable()`, right after `FirebaseApp.configure`, before anything else touches Firestore.
- **Online or offline** comes from `NWPathMonitor` (`ConnectivityMonitor`), not from Firestore metadata. Firestore's `isFromCache` does **not** mean the device is offline.
- **Writes while offline.** Confirm while offline writes to the cache and is sent when the connection returns. Never `await` the write's completion: it only completes when the server acknowledges it.
  - Listen with `includeMetadataChanges: true`, and read `hasPendingWrites` on the user's own availability document to show "Saved on this phone…".
- **Unconfirmed toggles** are stored by `DraftStore` in `UserDefaults` under `draft.<uid>.<sessionId>` as a JSON array of slot indices. The draft is per device, and isn't synced.
- **What needs a connection.** Creating a session, joining, signing in, and signing up need a connection. Each shows a clear message when offline instead of failing silently.
- **What works offline.** Toggling, Confirm, calendar import, and picking the final time all work offline and sync later.

### 4.7 External APIs

| API | Purpose | Notes |
|-----|---------|-------|
| Firebase Authentication | Email/password accounts (AC-01 to AC-03) | Free tier is enough. |
| Cloud Firestore | Sessions and availability, live sync, offline cache | Free tier: 50,000 reads/day. Keep listeners scoped to one session or to the Home query. |
| Cloud Functions + Firebase Cloud Messaging | Push "final time picked" (option A only) | Needs the Blaze plan and an APNs key (paid Apple Developer account). |
| EventKit / EventKitUI | Read busy times (AC-17); add the final event to the user's calendar | Reading needs full access; the event editor needs none on iOS 17+. |
| `ShareLink` | Share the invite message (AC-06) | — |
| Network framework (`NWPathMonitor`) | Detect offline (QR-04) | — |

### 4.8 Calendar availability (T-17, M2)

Each account saves free times on the Calendar tab. The M2 Compare implementation was designed to list several accounts by date and hour. The merged T-19 rules restrict root `availability/{uid}` reads to the owner, so that Compare query is blocked. This review preserves the privacy restriction. Shared comparison requires an agreed sharing policy and matching service queries. Session availability remains T-21 work. Root calendars stay private. T-34 uses busy blocks to derive an editable local session draft.

**Document** `availability/{uid}`, one per account:

| Field | Meaning |
|-------|---------|
| `userId` | The Firebase Auth uid; equals the document ID |
| `email` | The account's email, used as the person's label on the Compare screen. The rules require it to match the signed-in account. |
| `timeZoneID` | The writer's device time zone (IANA ID) at their last change. Informational for now. |
| `days` | A map from a `"yyyy-MM-dd"` civil date to that day's free times, as sorted, unique minutes after local midnight (for example `[540, 600]` is 9 AM and 10 AM). Days with no marks have no key. |
| `updatedAt` | Server timestamp of the last change |

A document exists only after the user's first mark. A missing document and an empty `days` map mean the same thing: no times marked.

**Writing** (`FirestoreDayMarksStore`, the app's `DayMarksStore` when Firebase is available):
- `setMarks(_:on:)` updates memory first, so the screen changes at once, then calls `setData(_, merge: true)` with all five fields, where `days` holds only the changed day: `{ "<date>": [minutes] }`, or `FieldValue.delete()` when the day becomes empty. Merging leaves the other days alone.
- The write is **not awaited**, as in [§4.6](#46-offline-and-persistence-ac-12-qr-04): it goes to Firestore's cache immediately and syncs when online. A server rejection sets the status to "couldn't save".

**Reading your own marks:** the store listens to its own document with `includeMetadataChanges: true`, starting the first time the screen reads it (not in `init`, which SwiftUI may call more than once).
- Before the first snapshot, the status is **loading**.
- `AvailabilityDraft` (OverlapCore) tracks each locally edited day, including cleared days. Incoming snapshots update untouched days but preserve local edits until a snapshot without pending writes contains the same marks for that day. This applies to the initial snapshot too, so loading and queued snapshots cannot undo newer taps. Unacknowledged edits keep the status at **saved on this phone** after loading finishes.
- Status: **saved on this phone** while writes are pending, **saved** once they're acknowledged, **couldn't save** after a listener error or a rejected write (until the next write succeeds).

**T-34:** Calendar opens in Busy mode. Busy and Free use separate private account stores
(`busyAvailability/{uid}` and `availability/{uid}`) with the same day-patch and cache behavior.
A busy mark represents 30 minutes from its selected civil start time, matching the standard session grid. Create Session can use busy
blocks for its date range to prefill the host's local My Times draft with the remaining identifiable
future slots. A slot that overlaps a busy block is left unselected. No matching busy blocks leaves
the new draft empty. The host can opt out before creation and can override any slot in My Times.
A new draft is saved after session creation. Nothing is shared until the host confirms the draft,
and later Calendar edits apply to future sessions.

**Calendar recovery (T-21 verification follow-up, 2026-11-12):** The Calendar tab offers **Try again**
after a listener or write failure. Retrying replaces the failed listener and replays only the
unacknowledged day edits, including explicit clears. It never uploads a whole unloaded calendar
or replaces other dates. `CalendarSyncState` keeps this behavior independent of the Firebase SDK
so the existing app-logic test package can exercise it. Each write has a per-day revision: a late
completion from an older edit cannot change the newer edit's status, and a successful write on
one date cannot hide a rejection on another. Cached snapshots update untouched dates but cannot
acknowledge local edits; acknowledgment requires a matching snapshot from the server with no
pending writes. Replacing a listener invalidates callbacks queued by the previous listener.

`ListenerBox` owns a thread-safe removal closure. Cancellation is terminal for that box: a
registration supplied after cancellation is removed immediately. Removal callbacks run outside
the lock, so SDK callbacks cannot deadlock the owner through reentrant cancellation. A retry
creates a new box. Compare installs its termination handler before attaching the listener.
No client retry bypasses Firestore permissions; deployed rules must still allow the operation.

**Compare (currently blocked):** `FirestoreAvailabilityDirectory` still queries the whole `availability` collection and parses records with `UserAvailability(documentID:fields:)`. The T-19 owner-only rule rejects this query, so the UI shows its load error and retry action. It must not fall back to fabricated shared records or silently relax permissions. Session-scoped comparison and a root-calendar sharing policy are separate follow-ups.

**Comparing:** `AvailabilityComparison.compare(day:minutes:userIDs:records:)` in `OverlapCore` ([§5.2](#52-overlapcore-api)) matches records on the same civil date and minute.
- Everyone selected counts toward the total, including people with no document or no marks; they count as not free.
- Duplicated IDs count once; records for people not selected are ignored.

**Time zones (known limitation).** Marks are civil dates and wall-clock hours, so "Mon 2 PM" from a user in Chicago and one in New York are treated as the same slot. All demo accounts are in one time zone, so this is accepted for M2. Sessions fix it with absolute slot times ([§4.3](#43-grid-geometry)).

**Rules** (in `code/firebase/firestore.rules`, tested in `code/firebase/tests/rules.test.ts`):

```
match /users/{userId} {
  allow read, write: if signedIn() && me() == userId;
}

match /availability/{userId} {
  allow read: if signedIn() && me() == userId;      // current T-19 owner-only policy
  allow create, update: if signedIn()
    && me() == userId
    && request.resource.data.keys().hasOnly(['userId', 'email', 'timeZoneID', 'days', 'updatedAt'])
    && request.resource.data.keys().hasAll(['userId', 'email', 'timeZoneID', 'days', 'updatedAt'])
    && request.resource.data.userId == me()
    && request.resource.data.email == request.auth.token.email
    && request.resource.data.timeZoneID is string
    && request.resource.data.timeZoneID.size() <= 64
    && request.resource.data.days is map
    && request.resource.data.days.size() <= 400
    && request.resource.data.updatedAt == request.time;
  allow delete: if signedIn() && me() == userId;
}
```

- **What other users can see.** The current T-19 policy denies another account's root-calendar read and unscoped collection listing. Root-calendar sharing is not implemented.
- **What the rules don't check.** Rules can't loop over a map, so each day's key format and minutes aren't validated. `UserAvailability(documentID:fields:)` ignores bad entries instead.

**Wiring until `AppServices` exists:** `AvailabilityServices` (app target) picks the implementations. When Firebase is configured (`FirebaseApp.app() != nil`, which needs the private `GoogleService-Info.plist`; see the T-14 startup note) and the app isn't launched with `-useFakeServices`, it returns `FirestoreDayMarksStore` and `FirestoreAvailabilityDirectory`. Otherwise a nonempty account ID uses `LocalDayMarksStore` (T-16); the directory is `LocalAvailabilityDirectory` (the current account plus the existing sample accounts), so the Compare screen still works in UI tests and without the private configuration.

### 4.9 Replacing the M1 mock sessions (M3)

Sessions today are M1 mock data. `SessionStore` keeps `PlanningSession` values in `UserDefaults` (`overlap.sessions`) on one phone, with `UUID` IDs and hour-based `TimeSlot`s. M3 moves sessions to Firestore using the types in [§4.1](#41-firestore-schema) and [§4.3](#43-grid-geometry). Each piece below has one owning task, so that two branches never rewrite the same file.

| Today (app target) | M3 replacement | Task |
|--------------------|----------------|------|
| `PlanningSession`, `Participant`, `TimeSlot` in `Models.swift` | `Session`, `Availability`, and `GridSpec` slot indices in `OverlapCore` | T-19 (models), T-21 (`Availability`). T-22 deletes the old types once nothing uses them. |
| `SessionStore.create`, `lookup`, `join` | `SessionService.createSession`, `joinSession(code:)` | T-20 |
| `SessionStore.saveTimes`, `PlanningSession.recommendations` | `AvailabilityService.confirm`, `GroupAvailability.combine` | T-21 (`Recommender` is M4, T-26) |
| `SessionStore.sessions`, `mySessions` (Home and the Sessions tab) | `SessionService.sessions(for:)` through `HomeViewModel` | T-22 (**done**) |
| `AvailabilityServices` (the T-17 stand-in) | `AppServices` in the environment ([§1](#1-architecture-overview)). Keep `AvailabilityServices` for the Calendar tab until every caller reads from `AppServices`. | T-20 adds `AppServices`; T-22 removes the stand-in. **Not done in T-22:** the Calendar and Compare tabs still read from it, and moving them changes T-16/T-17 code; left as a follow-up. |
| `Route.times(UUID)`, `.best(UUID)` | `Route.session(id: String)`, the shared Session screen ([§2.2](#22-screens)) | T-20 adds the route; T-22 removes the old cases and views (**done**, with `Route.confirm`, `ConfirmView`, and `Models.swift`) |
| `Route.confirm` and `ConfirmView` (host picks a time) | `sessions.setFinalSlot` in M4 (AC-15, T-27) | Hidden for Firestore sessions until T-27 |
| `SessionStore` auth state and appearance settings | Unchanged in M3. Moving them to `AppState` ([§3](#3-state)) is optional. | — |

**Rules for the handover:**
- **No migration.** Mock sessions already saved on a phone are not copied to Firestore. T-22 stops reading `overlap.sessions` and deletes that key at launch (done). The T-14 rule in [§1](#1-architecture-overview) about rewriting email-based IDs in local sessions is removed along with them. **(proposed)**
- **Friends tab.** The Friends tab and the friend picker on Start Session are not part of the spec. In M3 they stay as mock UI, and they don't add anyone to a Firestore session. People join only through a code or invite link (AC-06, AC-07). **Superseded in M4 by T-35:** see [§4.10](#410-friends-and-display-names-t-35-m4).
- **Fakes first.** Every new service ships with a fake in `Services/Fake/` in the same merge request, so `-useFakeServices` UI tests and Windows teammates are never blocked by Firestore.

### 4.10 Friends and display names (T-35, M4)

Implements US-08 and AC-18 to AC-20. Decided with Arsalan Ahmad on Dec 3: friends are found by **email**, every user has a **display name**, adding a friend is **instant and mutual** (no request to accept), and friends picked on Start Session are **added directly** as participants. The session code and **Send Invite** stay as they are.

**New Firestore data:**

| Path | Document ID | Fields | Written By | Read By |
|------|-------------|--------|------------|---------|
| `profiles/{uid}` | Firebase Auth uid | `userId: String`, `displayName: String` (1–40 characters after trimming) | The user | Any signed-in user, one document at a time (`get`; no `list`) |
| `emailIndex/{email}` | The account's email, lowercased | `userId: String` | The user, for their own sign-in email only, in the same batch as their profile | Any signed-in user, one document at a time (`get`; no `list`), so an email can be looked up but the index can't be browsed |
| `users/{uid}/friends/{friendUid}` | The friend's uid | `friendId: String`, `addedAt: Timestamp` | Either user (see the rules below) | The owner of the list |

The email is never stored in `profiles`, so friends see only names. `users/{uid}` (which holds the email) stays owner-only.

**Rules:**
- `profiles/{uid}`: create and update only by that user, with only `userId` and `displayName`, `userId == uid`, and a 1–40 character name. No delete.
- `emailIndex/{email}`: create and update only when `email == request.auth.token.email.lower()` and `userId == me()`. Delete only by the same user. No update to another uid.
- `users/{a}/friends/{b}`: read by `a`. Create when the fields are exactly `friendId == b` and `addedAt == request.time`, `a != b`, `profiles/b` exists (after the write), and either `me() == a`, or `me() == b` and the matching `users/b/friends/a` exists after the write. Adding a friend is one batch that writes both documents. Delete by `a` or `b`, so removing a friend removes both sides.
- `sessions/{id}` gets one more update case, **host adds a friend**: only `participantIds` changes, the host is `me()`, the list grows by exactly one uid appended at the end (what `arrayUnion` does), that uid isn't already in it, it is in the host's friends list (`exists(users/me/friends/uid)`), and the list stays at 200 or fewer. Friends are added one write per friend, after the session is created.

Knowing someone's exact email is enough to add them as a friend and then add them to sessions. That matches "instant and mutual"; a request-and-accept flow would replace the second write in the batch with a pending request.

**`OverlapCore` additions:** `UserProfile` (`userId`, `displayName`), `FriendLink` (`friendId`, `addedAt`), `DisplayName.normalize(_:)` (trims and collapses spaces; `nil` if empty or over 40 characters), and `EmailAddress.normalize(_:)` (trims and lowercases; `nil` unless it has one `@` with text on both sides and no spaces). Each has Swift Testing tests.

**Services (app target):**

```swift
protocol ProfileService: Sendable {
    /// The signed-in user's profile; nil until they set a name.
    func profile(userID: String) -> AsyncThrowingStream<UserProfile?, Error>
    /// Writes profiles/{me} and emailIndex/{my email} in one batch.
    func setDisplayName(_ name: String) async throws -> UserProfile
}

protocol FriendService: Sendable {
    /// The signed-in user's friends with their current names, sorted by name.
    func friends(userID: String) -> AsyncThrowingStream<[UserProfile], Error>
    func addFriend(email: String) async throws -> UserProfile
    func removeFriend(id: String) async throws
}

// SessionService gains:
func addParticipant(sessionID: String, userID: String) async throws
```

Errors use `FriendError`: `invalidEmail`, `noAccount`, `isYou`, `invalidName`, `offline`, `unauthenticated`, `unavailable`. Writes need a connection, as creating a session does. Both protocols have fakes (`FakePeopleDatabase`, shared like `FakeSessionDatabase`) and Firestore implementations, and `AppServices` gains `profiles` and `friends`.

**Screens and state:**
- **Name prompt (AC-18).** `SessionStore` listens to the signed-in user's profile. While it is loaded and has no name, `RootView` shows a sheet that can't be swiped away: "What's your name?" with a text field (`name.field`) and **Continue** (`name.save`). Home's greeting and Account use `displayName` once it exists; until then they fall back to the start of the email, as before.
- **Account.** Shows the name with an **Edit name** field and **Save** (`account.name`, `account.saveName`).
- **Friends tab (AC-19).** `FriendsViewModel`: `loadState`, `friends`, `email`, `isAdding`, `message`, `errorMessage`; `start()`, `addTapped()`, `removeTapped(id:)`. The screen shows an email field and **Add** (`friends.email`, `friends.add`), the list of names (`friends.row.<n>`) with a remove button on each, and the empty state when there are none.
- **Start Session (AC-20).** `StartSessionViewModel` gains `friends`, `selectedFriendIDs`, and `toggleFriend(id:)`. The form lists friends with checkmarks (`start.friend.<n>`); with no friends it says to add some on the Friends tab. After `createSession`, it calls `addParticipant` for each selected friend. If some fail, the session is still created and the created screen says how many couldn't be added, so the host can send the code instead. The created screen keeps the code, **Copy**, **Send Invite**, and **Open**, and lists the friends that were added.

### 4.11 Delete or leave a session (T-36)

The Session toolbar offers **Delete session** to the host or **Leave session** to other participants.
The user confirms the action. A successful request returns them to the tab they came from and clears their local draft.
A failed request shows an error and allows a retry. Both actions require a connection.

The host deletes the session, its join-code mapping, and the current participants’ confirmed
availability documents in one Firestore transaction. A participant removes only their own membership
and availability in one transaction. They can join again with the same code or be added by the host.
Rules enforce the roles and coupled writes. The Home query reflects both changes through its
existing listener. Personal calendar marks stay private and are unaffected.

## 5. Tech Stack

Libraries and frameworks the app uses. Development tools, language, and SDK versions are listed in the [README](./README.md#setup).

| Purpose | Technology |
|---------|------------|
| UI | SwiftUI, iOS 17+ |
| Navigation | `NavigationStack` with a `[Route]` path |
| State | MVVM with `@MainActor @Observable` ViewModels |
| Shared logic | `OverlapCore` local Swift package |
| Accounts | Firebase Authentication (email/password) |
| Database, sync, offline | Cloud Firestore, from the Firebase iOS SDK via Swift Package Manager (`FirebaseAuth`, `FirebaseFirestore`, `FirebaseMessaging`) |
| Notifications | FCM + Cloud Function (TypeScript), or local notifications **(proposed: FCM)** |
| Calendar | EventKit, EventKitUI |
| Invites | `ShareLink`; URL scheme `overlap://join?code=…` |
| Tests | Swift Testing (`OverlapCore`, ViewModels); XCUITest (UI flows, with fake services); `@firebase/rules-unit-testing` on the Firestore emulator (rules) |
| Formatting | `swift format` (included with the Swift toolchain on macOS and Windows) |

### 5.1 Code layout

```
code/
  Overlap.xcodeproj
  Overlap/
    OverlapApp.swift            @main: FirebaseApp.configure(), builds AppServices, handles onOpenURL
    AppState.swift
    Route.swift
    Views/                      Login/, Home/ (HomeView, SessionsView, SignedInTabs, UpcomingSessionsList, UpcomingSessionRow, HomeRowText), StartSession/, JoinSession/, Session/ (SessionView, SessionGridView, SessionDayListView, SessionCell, SessionGridFormatter; AddToCalendarButton with T-27),
                                Calendar/ (proposed: CalendarView, CalendarMonthView, CalendarDayStrip, CalendarDayCell, DaySlotsView, CalendarDayBadge, SlotState, SlotRow),
                                Compare/ (T-17: CompareView, ComparePeopleList, OverlapSlotsView)
    ViewModels/                 One file per ViewModel in §3
    Services/
      Protocols/                The protocols in §5.4, plus AppServices
      Firebase/                 FirebaseAuthService, FirestoreSessionService, FirestoreAvailabilityService; T-17: FirestoreDayMarksStore, FirestoreAvailabilityDirectory, ListenerBox
      Device/                   EventKitCalendarService, NWConnectivityMonitor, UserDefaultsDraftStore, notification services
      Fake/                     In-memory versions of every service, with sample data
    Resources/                  Assets.xcassets, Localizable.xcstrings, Info.plist entries
    GoogleService-Info.plist    Not committed (in .gitignore)
  OverlapTests/                 ViewModel tests using the fake services
  OverlapUITests/               XCUITest flows, launched with -useFakeServices
  OverlapCore/
    Package.swift               swift-tools-version 6.0; platforms [.iOS(.v17), .macOS(.v14)] (ignored on Windows); no dependencies
    Sources/OverlapCore/
      Models/                   Session, Availability, GridSpec, CalendarDate, CalendarMonth, UserAvailability (T-17)
      Logic/                    GroupAvailability, Recommender, SessionCode, BusySlots, MonthGrid, CalendarSlots, DayMarksStore, AvailabilityComparison (T-17)
    Tests/OverlapCoreTests/
  firebase/
    firebase.json               Firestore rules path; emulator ports (Firestore 8080, UI 4000)
    .firebaserc                 Projects: "default" is demo-overlap (tests); "prod" is overlap-b7f52 (deploys, T-23)
    package.json                Dev dependencies: vitest, @firebase/rules-unit-testing, firebase; "test": "vitest run"
    package-lock.json           Committed (T-23), generated with Node 24, so CI can run `npm ci`
    firestore.rules
    tests/rules.test.ts         Rules tests; initializeTestEnvironment({ projectId: "demo-overlap" })
    functions/                  package.json, src/index.ts (option A only)
```

**Firebase tooling versions:** Node.js 24.12 or later (required by `@firebase/rules-unit-testing` 6 and Vitest 5), Java 17 or later (for the emulators), and the latest Firebase CLI. Rules tests always use the project ID `demo-overlap`. Firebase treats any `demo-` project as local-only, so tests never touch the real project.

**Info.plist entries (app target):**

| Key | Value |
|-----|-------|
| `NSCalendarsFullAccessUsageDescription` | "Overlap reads when you're busy to pre-fill your availability. Event details never leave your phone." |
| `CFBundleURLTypes` | One entry with URL scheme `overlap` |
| `UIBackgroundModes` | `remote-notification` (option A only) |

- The app target adds `OverlapCore` as a **local package** in Xcode (**File → Add Package Dependencies → Add Local**).
- Use Xcode 16 **folder-synced groups**, so adding files doesn't change `project.pbxproj`.
- Set `EXCLUDED_SOURCE_FILE_NAMES` to `.gitkeep` and `Info.plist` in both build configurations. Folder-synced groups must not copy placeholder files or the source plist into the app bundle; `INFOPLIST_FILE` processes the plist separately.

### 5.2 `OverlapCore` API

These are the functions the app relies on. Each one needs Swift Testing tests in `OverlapCoreTests`, which run on macOS and Windows.

```swift
public struct GroupAvailability: Equatable, Sendable {
    public var counts: [Int]          // counts.count == grid.slotCount; counts[i] = confirmed participants free in slot i
    public var respondedCount: Int    // participants with an Availability document
    public var participantCount: Int  // session.participantIds.count

    public static func combine(_ availabilities: [Availability],
                               participantIds: [String],
                               grid: GridSpec) -> GroupAvailability
}
```

**`combine` rules:**
- Ignore availability from users who aren't in `participantIds`.
- Ignore slot indices outside `0 ..< grid.slotCount`.
- Count a duplicate index once.
- An empty `slots` array counts as responded, with zero free slots.

```swift
public struct Recommendation: Equatable, Sendable {
    public var slot: Int
    public var freeCount: Int
}

public enum Recommender {
    public static func recommend(_ group: GroupAvailability,
                                 grid: GridSpec,
                                 now: Date,
                                 limit: Int = 3) -> [Recommendation]
}
```

**`recommend` rules (AC-13):**
- Return `[]` if `respondedCount < 2`.
- Skip slots with `freeCount == 0`, and slots whose start is before `now` (a slot that has already started counts as past). **As built (T-26):** a slot starting exactly at `now` counts as started, the same rule as `SessionGridFormatter.hasStarted`, so a recommendation is never a slot the host can't pick. An invalid grid, or `counts` that don't match `grid.slotCount`, gives `[]`.
- Sort by `freeCount` descending, then by `slot` ascending (earliest first).
- Return at most `limit` results.
- Each recommendation is one slot (the event length is `slotMinutes`); see [§7](#7-answers-to-specs-open-questions-proposed).

```swift
public enum SessionCode {
    public static let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")  // no 0, O, 1, I, L
    public static let length = 6
    public static func generate<R: RandomNumberGenerator>(using rng: inout R) -> String
    public static func generate() -> String                  // uses SystemRandomNumberGenerator
    public static func normalize(_ input: String) -> String?  // uppercase, strip spaces and "-"; nil unless 6 alphabet characters
}

public enum BusySlots {
    public static func busySlots(_ busy: [DateInterval], grid: GridSpec) -> Set<Int>
    public static func freeSlots(busy: [DateInterval], grid: GridSpec) -> Set<Int>  // all slots minus busySlots
}

public enum SyncStatus: Equatable, Sendable {
    case notConfirmed, unconfirmedChanges, savedLocally, saved
    /// Rules in order (first match wins): no document → .notConfirmed; draft != confirmed → .unconfirmedChanges;
    /// hasPendingWrites → .savedLocally; otherwise .saved.
    public static func derive(hasConfirmed: Bool, draft: Set<Int>, confirmed: Set<Int>, hasPendingWrites: Bool) -> SyncStatus
}

public enum HeatLevel {
    /// 0 when count == 0; otherwise 1...4 by count / participantCount: <= 25% → 1, <= 50% → 2, <= 75% → 3, else 4.
    public static func level(count: Int, participantCount: Int) -> Int
}

public enum SessionList {
    /// Keeps sessions where now < grid.lastDayInterval().end; sorts by grid.startDate, then createdAt (both ascending).
    public static func upcoming(_ sessions: [Session], now: Date) -> [Session]
}

public enum InviteLink {
    public static func url(code: String) -> URL                          // overlap://join?code=CODE
    public static func code(from url: URL) -> String?                    // scheme "overlap", host "join", query "code"; normalized
    public static func message(eventName: String, code: String) -> String  // the invite text in §2.2
}
```

**Formatting** (day names, "3:00 PM") is done in the app with `Date.FormatStyle` set to the session's time zone, not in `OverlapCore`.

#### Calendar types (T-15)

The calendar screen works in civil dates (a year, month, and day on the wall calendar), not instants. Its types are in `Models/CalendarDate.swift`, `Models/CalendarMonth.swift`, `Logic/MonthGrid.swift`, `Logic/CalendarSlots.swift`, and `Logic/DayMarksStore.swift`. The full contract and edge cases are in [docs/plans/t-15-calendar-interface.md](./docs/plans/t-15-calendar-interface.md) §4.3.

```swift
public struct CalendarDate: Hashable, Comparable, Codable, Sendable {  // Codable as one "yyyy-MM-dd" string
    public static let supportedYears = 1900...2100
    public let year: Int, month: Int, day: Int
    public init?(year: Int, month: Int, day: Int)          // nil for impossible dates and unsupported years
    public init(_ instant: Date, in timeZone: TimeZone)      // civil date on that zone's wall clock
    public init?(isoString: String)                          // strict "dddd-dd-dd"
    public var isoString: String
    public var weekday: Int                                  // 1 = Sunday ... 7 = Saturday
    public func adding(days: Int) -> CalendarDate
    public func instant(minuteOfDay: Int, in timeZone: TimeZone) -> Date?  // wall clock; nil outside 0..<1440
}

public struct CalendarMonth: Hashable, Comparable, Sendable {
    public let year: Int, month: Int
    public init?(year: Int, month: Int)
    public init(containing date: CalendarDate)
    public var next: CalendarMonth, previous: CalendarMonth  // stay put at Dec 2100 and Jan 1900
    public var days: [CalendarDate]
    public func defaultSelection(today: CalendarDate) -> CalendarDate  // today if in this month, else the 1st
}

public enum MonthGrid {
    public static func weeks(of month: CalendarMonth, firstWeekday: Int) -> [[CalendarDate?]]  // rows of 7; nil = blank
    public static func weekdayOrder(firstWeekday: Int) -> [Int]
}

public enum CalendarSlots {
    public static let hourlyNineToNine: [Int]  // minutes after midnight: 540, 600, ..., 1200
    public static func isPast(day: CalendarDate, minuteOfDay: Int, now: Date, in timeZone: TimeZone) -> Bool
    public static func openMinutes(day: CalendarDate, minutes: [Int], now: Date, in timeZone: TimeZone) -> [Int]
    public enum BulkAction: Equatable, Sendable { case selectAll, clear, unavailable }
    public static func bulkAction(marked: Set<Int>, open: [Int]) -> BulkAction
    public static func applying(_ action: BulkAction, to marked: Set<Int>, open: [Int]) -> Set<Int>
}
```

**Rules:**
- Dates are always Gregorian. Day arithmetic is pure integer math. Instants come from a Gregorian `Calendar` with an explicit time zone, so DST days keep their wall-clock times.
- Only years 1900...2100 are supported, which avoids the Julian cutover. `init(_:in:)` and `adding(days:)` outside that range are programmer errors (`precondition`).
- A slot is past once its start is before `now`, so the current hour is past. A slot with no instant counts as past.
- Bulk actions touch only open slots. Marks on past slots are kept.

#### Calendar-day availability (T-16)

`CalendarDay` in OverlapCore owns one `CalendarDate` and a set of available start minutes (`0..<1440`). Empty means unavailable. Repeated selections replace the same minute; dates and minute values, rather than row positions, identify selections. `setAvailable(_:at:)` selects or clears a valid minute.

`AvailabilityTimeSlot` (checkbox 2) holds `startMinute`, exclusive `endMinute`, and `isAvailable`, with no UI or Firebase dependency. Its failable initializer accepts only intervals within one civil day: `0 <= start < end <= 1440`. Its `id` is the minute range, so selecting or clearing it does not change identity; the containing `CalendarDay.id` supplies the date.

`CalendarDay.timeSlots(startMinutes:durationMinutes:)` reconstructs sorted, unique intervals from the requested grid and sets each availability state from the saved start minutes. Duration defaults to 60 minutes for the existing hourly calendar; 30-minute grids are supported too. Invalid starts, nonpositive durations, and intervals crossing midnight are skipped without modifying the saved day. These are wall-clock intervals in the account's time zone under the M2 convention, not elapsed-time intervals across DST transitions. The grid determines duration; the existing start-minute storage format remains unchanged.

`CalendarDay` encodes as `{ "date": "yyyy-MM-dd", "availableMinutes": [540, 600] }`, with sorted unique minutes. It has no UI or Firebase imports. `UserAvailability.calendarDay(on:)` and `setDay(_:)` bridge this model to Arsalan's existing per-account `days` map, retaining the user, email, and time-zone metadata and removing empty days. The Firestore schema and Compare calculations stay compatible.

Time values follow the existing M2 civil-date/wall-clock convention in §4.8. A day is not an absolute instant; the containing account supplies `timeZoneID`. Changing a display grid does not silently resample existing saved starts. Cross-zone session comparisons remain the M3 work described in §4.3.

T-16 ships one issue #10 checkbox per MR. The first adds the calendar-day model; explicit interval availability follows in the second. Interaction, immediate refresh, saving, loading, stable identity, multiple-day support, backend transfer, and integration each receive their own review increment. Local persistence will implement the existing `DayMarksStore` contract; the model increment does not change which store the app selects.

#### T-16 local persistence

`LocalDayMarksStore` (app target, Foundation/Observation only) implements `DayMarksStore` and `MarksSyncReporting`. It lazily reads a versioned JSON file in Application Support/Overlap/Availability on first use, and writes the complete account snapshot atomically after each edit. Filenames use a lowercase SHA-256 digest of the user ID so accounts have separate fixed-length paths, including on case-insensitive filesystems. Each file records its owner, time-zone identifier, and sorted `CalendarDay` records. Empty days are omitted; the last entry wins if an imported file repeats a date. The directory is injectable for real-file tests.

Reads and writes stay on the main actor, matching the existing synchronous store contract. A successful write reports `savedLocally`, displayed as “Saved on this device.” Failed reads or writes report `failed`. An unreadable, wrong-owner, or unsupported-version file is preserved and blocks writes for that instance, rather than replacing potentially recoverable data. A failed write retains the attempted selection in memory and shows the error status. This store does not claim that local-only edits have synchronized to Firebase.

The app factory uses this store for nonempty account IDs when Firebase is unavailable or fake auth is explicitly selected. RootView still constructs a fresh calendar for each account ID. Reopening with a new store reconstructs rows, badges, and bulk-action state from disk without a separate user action. Empty IDs retain the in-memory store; production Firebase continues using its own persistent cache. The standalone CalendarView initializer keeps its injectable in-memory default for previews and isolated tests.

#### T-16 availability transfer

`UserAvailability` is Codable as account metadata plus a `days` map keyed by strict ISO civil dates, with sorted valid start-minute arrays. `documentFields` returns the same fields without a Firebase dependency; `updatedAt` remains the server adapter's responsibility. Decoding uses the existing tolerant date/minute normalization, and does not reinterpret time zones or grid durations.

`LocalDayMarksStore.availability(email:)` exports the loaded account record, including its saved time-zone identifier. `replaceAvailability(_:)` explicitly replaces that account's local snapshot, rejects records belonging to another user or an unreadable existing file, and commits atomically. A failed replacement restores the previous in-memory record and reports failure. Regular local edits use the current device zone for subsequent saves. Transfer is explicit; this does not automatically upload or overwrite Firestore documents on sign-in.

#### T-16 calendar/backend integration

The shared `DayMarksStore` keeps Vincent's synchronous API and gains default `calendarDay(on:)` / `setDay(_:)` adapters for Kush's model. Calendar taps and bulk writes use those adapters; both the local and Firestore stores accept the same valid start-minute sets. Firestore normalizes incoming marks with CalendarDay before updating its draft and sending the day patch, retaining Arsalan's partial-day merge and acknowledgment handling.

When Firebase is configured, Compare still uses the live Firestore directory. Otherwise `LocalAvailabilityDirectory` lazily reads the current account's saved local record when comparison starts, includes the existing sample accounts for the non-Firebase development path, and returns one snapshot. It reports a load error for unreadable local records rather than silently treating them as unavailable. Reopening Compare reloads local marks; this fallback does not promise cross-window or network live sync. RootView passes the signed-in account identity to the directory factory.

The integration tests exercise real local files through the day-store contract, serialized account fields through the existing Firestore parser, and the production Compare view model. The implementation uses existing teammate interfaces; no claim of live teammate discussion or live Firebase verification is made.

#### T-16 selection and verification

The Calendar view routes row taps to `CalendarViewModel.toggle(minuteOfDay:)`. That method reconstructs the selected `CalendarDay`, toggles its available start minute, and writes the updated day through `DayMarksStore`. Past and unlisted starts remain ignored; tapping a date only focuses it. The view model normalizes injected grids to sorted, unique starts in `0..<1440`, preventing duplicate row IDs. Row identity is the start minute within the selected civil date; the view accessibility identifier already combines the ISO date and minute, not a screen index. The existing revision counter refreshes computed rows and badges even for stores without Observation.

`code/Package.swift` builds only the production Foundation/Observation calendar state and fake services as a test module. It runs `code/OverlapTests` on macOS without UIKit or Firebase, including the existing Compare tests. The app remains the Xcode target; this test harness does not replace its build. Run `swift test --package-path code` and the separate Core suite.

The remaining issue #10 increments are stacked in checkbox order. Each MR targets the preceding branch for a focused diff; after merging its dependency into main, retarget the next MR to main before merging. Preserve merge commits for this stack. The final branch contains the combined implementation; no MR is automatically approved or merged.

#### Availability comparison (T-17)

```swift
public struct UserAvailability: Equatable, Sendable {
    public var userId: String, email: String, timeZoneID: String
    public var days: [CalendarDate: Set<Int>]          // empty days are dropped
    public init(userId: String, email: String, timeZoneID: String, days: [CalendarDate: Set<Int>] = [:])
    public init?(documentID: String, fields: [String: Any])  // nil unless fields["userId"] == documentID; skips bad entries
    public func marks(on day: CalendarDate) -> Set<Int>
    public var isEmpty: Bool
    public static func storedMinutes(_ minutes: Set<Int>) -> [Int]  // sorted, in 0..<1440
}

public enum OverlapLevel: Equatable, Sendable { case none, partial, full }

public struct SlotOverlap: Equatable, Sendable {
    public var minuteOfDay: Int
    public var freeUserIDs: [String]   // in the order of userIDs
    public var totalCount: Int         // everyone compared, with or without a record
    public var freeCount: Int
    public var level: OverlapLevel
}

public enum AvailabilityComparison {
    public static func level(freeCount: Int, totalCount: Int) -> OverlapLevel
    public static func compare(day: CalendarDate, minutes: [Int], userIDs: [String],
                               records: [String: UserAvailability]) -> [SlotOverlap]   // one per minute, same order
    public static func fullOverlapCount(day: CalendarDate, minutes: [Int], userIDs: [String],
                                        records: [String: UserAvailability]) -> Int
}
```

**`level` rules:** `.none` when `freeCount == 0` or `totalCount == 0`; `.full` when `freeCount == totalCount`; otherwise `.partial`.

### 5.3 Minimum tests per area

| Area | Must cover |
|------|------------|
| `GridSpec` | Default sizes (28 per day, 196 total); index ↔ position round-trip; `interval(of:)` in a non-UTC zone; a DST-change week keeps the same wall-clock times; `slots(overlapping:)` at the edges (an interval ending exactly at a slot start doesn't overlap it); `isValid` |
| `GroupAvailability` | Counts add up across participants (AC-10); outsiders, out-of-range indices, and duplicates are ignored; responded vs participant counts |
| `Recommender` | Fewer than 2 responded → empty; ordering and tie-break; past slots and zero-count slots excluded; limit of 3 |
| `SessionCode` | Generated codes use only the alphabet and are 6 characters (use a seeded generator in tests); normalize accepts `"k7m q2x"` and `"K7M-Q2X"`, and rejects `"O0O0O0"` and 5- or 7-character input |
| `BusySlots` | A partial overlap marks the slot busy; events outside the grid are ignored; `freeSlots` is the complement |
| `SyncStatus`, `HeatLevel`, `SessionList`, `InviteLink` | Every rule order and bucket boundary; past sessions dropped and sort order; URL round-trip; wrong scheme, host, or missing code → `nil` |
| `UserAvailability`, `AvailabilityComparison` (T-17) | The task's example (2 of 3 free); only the same date matches; missing and empty records count as not free but toward the total; duplicates and unselected records ignored; nobody selected → none; every `level` bucket; parsing skips bad dates, out-of-range or non-integer minutes, and non-list days; mismatched `userId` → nil |
| Firestore rules, M2 (T-17) | Owner can create, merge one day, remove a day, and delete; others can't read or write `users/{uid}` or write someone else's availability; signed-in users can get and list availability, signed-out users can't; email must match the token; `updatedAt` must be server time; extra or missing fields and a non-map `days` are rejected; sessions stay denied |
| Firestore rules | The create transaction (session + code) succeeds for the host, and fails for a code doc pointing at someone else's session or with a mismatched code; the Home `arrayContains` query succeeds; joiner can add only themselves; duplicates rejected; participant can't remove others; only host sets `finalSlot`, and only in range; can't write another user's availability; non-participant can't read; `sessionCodes` can't be listed |
| ViewModels | Draft loads only after both first snapshots; confirm writes the draft and clears it; draft survives a new ViewModel; remote confirm updates the draft only when there are no unconfirmed changes; import replaces a non-empty draft only after confirmation; host-only pick; past slots can't be picked |
| UI (XCUITest) | Sign up → Home; start → code shown; join with valid and invalid codes; toggle and confirm |

**T-24 UI fixtures and scope (updated Nov 19):** Interaction tests use `-useFakeServices` and
`-uiTestSession` together to seed one in-memory session (`K7MQ2X`) for joining. The fixture is
created only in Debug, never in the live container, and never persisted. Each test launches signed
out and creates a fresh fake account through the existing login's explicit create-account mode.
The suite covers sign-up to Home, Start/code/open, malformed and missing join codes, valid joining,
and an invite received before authentication that waits for an explicit Join tap. It uses existing
screen labels where legacy screens do not yet expose their design identifiers. With T-22 merged,
the grid test covers toggling on/off, confirming into Group counts, reopening the saved selection
from Home, and confirming an empty selection. These deterministic tests use in-memory services;
they do not establish persistence across a process restart or live two-device synchronization.

**Live UI verification (T-24):** A separate `OVERLAP_FIREBASE_UI_CHECKS=1` opt-in enables
an XCUITest using the production service container and local Firebase configuration. It records
unique disposable account emails in the test runner's Documents directory before signup. The
operator verifies administrator cleanup access before running, then deletes only these accounts
and their verification session/profile/Calendar records and verifies their absence. Ordinary UI
runs skip this test; no live flag or credentials are committed to the shared scheme. The flow
checks signup/sign-in errors, session creation/sharing/joining, confirmed group counts and
relaunch persistence. Calendar marks remain private; Compare's collection query is still denied.

**Native Firebase verification (T-20):** Regular unit/UI tests always use fake services. An
explicit `OVERLAP_FIREBASE_LIVE_CHECKS=1` Test-action environment variable enables the native
adapter integration test on a dedicated simulator with local Firebase configuration. It creates
unique temporary host/guest accounts and a session, verifies creation, normalized/idempotent join,
membership privacy, lists and shared availability, then signs out. Before any account creation it
writes a cleanup manifest of attempted email addresses (no passwords or tokens) into the test app's
Documents directory. The operator must remove only these test accounts and documents with an
administrator account, verify cleanup, and remove the manifest before another live run. Default
CI and ordinary Test actions do not enable this check. This complements deterministic service and
ViewModel tests; it does not replace the two-device and offline acceptance checks.

### 5.4 Service protocols (app target)

**T-20 implementation increments (Nov 18):** One MR covers each issue #14 checklist item.
`SessionService.sessions(for:)` takes the signed-in UID explicitly, matching Home's account-scoped
subscription; an adapter rejects other UIDs. `AppServices` initially holds `auth`, `sessions`, and
`connectivity`, the dependencies used by T-20. T-21/T-22 extend it with availability/drafts and
notification/calendar services as those implementations land, rather than shipping placeholder
implementations that appear to save real data. T-21 (Nov 18) added `availability` (`FirestoreAvailabilityService` live, `FakeAvailabilityService` with a shared `FakeAvailabilityDatabase` in fake mode) and `drafts` (`UserDefaultsDraftStore` live, `InMemoryDraftStore` in fake mode). The existing Calendar factory stays in place. The SwiftUI `services` environment value remains
optional until the root injects it; missing injection never selects fake storage.
The fake session database is shared by injected fake services and supports live streams, membership,
code collisions, host-only finalization, and cancellation. Fake mode is selected explicitly by
`-useFakeServices`; production without Firebase returns an unavailable error.

**Firestore adapter (T-20 checklist 2):** Creation retries at most five code collisions and writes the
session and code atomically. The service returns only after the transaction is acknowledged; it never
reports a locally queued create as successful. Joining reads the code from the server, adds only the
signed-in UID with `arrayUnion`, then reads the session. With the reviewed rules, a denied join update
after a valid code lookup indicates the 200-member capacity limit; deployment/rule errors require
checking the deployed release. Create/join require an online path. Streams permit cached data but
validate records and terminate on sign-out/account changes. `NWConnectivityMonitor` supplies path
status; its initial state is offline until the first path update. App startup injects this live
container, or the shared fake container only with `-useFakeServices`. Existing local session screens
are replaced in the subsequent Start/Join increments; wiring services alone does not migrate them.

T-20's route delivers a real session to a focused session entry screen. T-21/T-22 supply the full
availability grid and Home/list replacement; until those land, the entry screen must state that
availability entry is unavailable rather than save into the old phone-only PlanningSession store.
View models never start tasks in initializers. Start/Join operations expose loading/error state,
check connectivity, suppress repeated submissions, and preserve the same created result on retry.
T-24 adds native unit/UI test targets and a shared scheme in separate review increments. These
prerequisites precede T-20 checklist item 6 so its native verification can run. `InviteRoutingState`
stores only a pending normalized code; RootView owns navigation and consumes it once on sign-in.
The welcome sheet is suppressed for that invite, and any account change resets the navigation stack.
New MRs target `main` and name their prerequisite MRs in the description. Feature branches remain
incremental; their diffs include prerequisites until those merge into main. Review and merge the
prerequisites first. This avoids losing reviewed work in a dependency branch that has already
merged. Teammates approve and merge; this session does not approve or merge its own MRs.

```swift
protocol AuthService: Sendable {
    var currentUserID: String? { get }
    var currentUserEmail: String? { get }
    func authStateChanges() -> AsyncStream<String?>          // emits the uid or nil, starting with the current value
    func signUp(email: String, password: String) async throws
    func signIn(email: String, password: String) async throws
    func signOut() throws
}

protocol SessionService: Sendable {
    func sessions(for userID: String) -> AsyncThrowingStream<[Session], Error>
    func session(id: String) -> AsyncThrowingStream<Session, Error>
    func createSession(name: String, grid: GridSpec) async throws -> Session
    func joinSession(code: String) async throws -> Session    // code is already normalized; throws SessionError
    func setFinalSlot(sessionID: String, slot: Int, onError: @escaping @Sendable @MainActor (Error) -> Void)
                                                              // not async: write goes to the cache; onError if the server rejects it
}

struct AvailabilitySnapshot: Equatable, Sendable {
    var availabilities: [Availability]
    var ownHasPendingWrites: Bool
}

protocol AvailabilityService: Sendable {
    func availability(sessionID: String) -> AsyncThrowingStream<AvailabilitySnapshot, Error>
    func confirm(sessionID: String, slots: Set<Int>, source: Availability.Source,
                 onError: @escaping @Sendable @MainActor (Error) -> Void) throws
        // not async: write goes to the cache. Throws for problems found before writing
        // (signed out, no backend, more than 1344 slots); onError if the server rejects it (T-21)
}

protocol CalendarService: Sendable {
    func requestReadAccess() async -> Bool
    func busyIntervals(in interval: DateInterval) async throws -> [DateInterval]
}

protocol DraftStore: Sendable {
    func load(sessionID: String, userID: String) -> Set<Int>?
    func save(_ slots: Set<Int>, sessionID: String, userID: String)
    func clear(sessionID: String, userID: String)
}

protocol ConnectivityMonitor: Sendable {
    var isOnline: Bool { get }
    func updates() -> AsyncStream<Bool>                       // starts with the current value
}

enum SessionError: Error, Equatable, Sendable {
    case notFound, offline, full, codeGenerationFailed
    case unauthenticated, unavailable, invalidInput, noAccess, malformedData
}
```

**Exception: `DayMarksStore` (T-15).** The calendar screen reads and writes marks through one protocol that lives in `OverlapCore` (`Logic/DayMarksStore.swift`), not in the app target:

```swift
@MainActor public protocol DayMarksStore: AnyObject {
    func marks(on day: CalendarDate) -> Set<Int>
    func setMarks(_ minutes: Set<Int>, on day: CalendarDate)
    func markedDays(in month: CalendarMonth) -> [CalendarDate: Int]
}
```

- **Why Core:** T-16 builds its day objects and persistence against it without waiting for the package to be linked to the app. Conforming types that need Observation live in the app target.
- **Why synchronous and not `Sendable`:** reads come from memory and writes go to Firestore's cache without waiting for the server ([§4.8](#48-calendar-availability-t-17-m2)), so both stay on the main actor.
- **Temporary wiring:** until `AppServices` exists, `RootView` gets the store from `AvailabilityServices.marksStore(userID:email:)` and passes it to `CalendarView`, with `.id(userID)` so a different account gets a fresh screen. Move the store into `AppServices` when it arrives.

**T-17 protocols (app target):**

```swift
enum MarksSyncStatus: Equatable { case localOnly, loading, saved, savedOnDevice, failed }

/// Adopted by stores that save marks somewhere, so the Calendar tab can show their status.
@MainActor protocol MarksSyncReporting: AnyObject {
    var syncStatus: MarksSyncStatus { get }
}

/// Reads every account's saved availability for the Compare screen.
protocol AvailabilityDirectory: Sendable {
    func allAvailability() -> AsyncThrowingStream<[UserAvailability], Error>  // emits on every change
}
```

`CalendarViewModel.syncStatus` is the store's status when it adopts `MarksSyncReporting`, otherwise `.localOnly`.

### 5.5 Working on Windows (VS Code)

Xcode and the iOS Simulator run only on macOS, so the two Windows teammates **cannot build or run the app**. They can still own real, tested parts of it:

| Work area | Tools on Windows | Examples |
|-----------|------------------|----------|
| `OverlapCore` | VS Code + Swift extension (swiftlang) + Swift toolchain for Windows; `swift build`, `swift test` | Everything in [§5.2](#52-overlapcore-api) |
| Firebase backend | VS Code + Node.js + Firebase CLI + Emulator Suite (needs Java) | `firestore.rules` and its tests, the Cloud Function |
| Documents and testing | VS Code | spec, design, TESTING.md, manual test scripts |

Rules that keep the split working:
- `OverlapCore` must not import SwiftUI, UIKit, EventKit, or Firebase.
- Before merging `OverlapCore` changes, run `swift test` on both macOS and Windows at least once per milestone, to catch `Calendar`/`TimeZone` differences between Foundation on the two platforms.
- Windows teammates never edit `Overlap.xcodeproj`.
- Add a `.gitattributes` with `* text=auto eol=lf`, so Windows checkouts don't convert files to CRLF line endings and create noisy diffs.
- For UI work, Windows teammates pair with a Mac teammate (screen share). They test on the Mac teammate's simulator or iPhone, on a CS lab Mac, or through TestFlight once the team has a paid developer account. Every merge request that changes the app target is run on a Mac before merging.

### 5.6 Continuous integration and deployment (T-23, M3)

GitLab CI runs the checks from the [README](./README.md#checks) on every merge request and on `main`, so a merge request can't break `main` unnoticed. The pipeline is defined in `.gitlab-ci.yml` at the repository root.

| Stage | Job | Image or runner | Runs | Passes when |
|-------|-----|-----------------|------|-------------|
| `test` | `core-tests` | `swift:6.2` (Linux) | Merge requests, `main` | `swift test --package-path code/OverlapCore` passes |
| `test` | `format` | `swift:6.2` (Linux) | Merge requests, `main` | `swift format lint --strict --recursive code/Overlap code/OverlapCore` reports nothing (T-23 fixes the existing findings first). Linting doesn't compile, so it can check app files on Linux. |
| `test` | `rules-tests` | `node:24` plus OpenJDK 21 and `firebase-tools` | Merge requests, `main` | `npm ci`, then `firebase emulators:exec --only firestore --project demo-overlap "npm test"`, in `code/firebase` |
| `build` | `ios-build` | A macOS runner with Xcode (tag `macos`) | Merge requests, `main`, **only if** a macOS runner exists | The `xcodebuild … build` command from the README succeeds. With T-24's test targets, it also runs `xcodebuild test` against `-useFakeServices`. |
| `deploy` | `deploy-rules` | `node:24` plus `firebase-tools` | `main` only, **manual** (`when: manual`), after every `test` job passes | `firebase deploy --only firestore:rules --project prod` succeeds |

**Rules:**
- **Only changed areas run.** `core-tests` runs when `code/OverlapCore/**` changes, `rules-tests` and `deploy-rules` when `code/firebase/**` changes, and every job when `.gitlab-ci.yml` changes. Use `rules: changes:`.
- **No secrets in the repository.** `deploy-rules` reads a Firebase service account key from a **masked, protected, file-type** CI/CD variable, `GOOGLE_APPLICATION_CREDENTIALS`. Protected variables are available only to protected branches, so merge-request pipelines can't read it. The key only needs permission to deploy rules (the *Firebase Rules Admin* role).
- **Tests never touch the real project.** `rules-tests` always uses `demo-overlap`. Only `deploy-rules` names `prod`.
- **The iOS build is a merge check only when it can run.** If the course GitLab has no macOS runner, `ios-build` is left out, and a Mac teammate runs the README build and test commands before merging (as in [§5.5](#55-working-on-windows-vs-code)). The merge request description says which one happened.
- **Caching.** Cache `code/OverlapCore/.build` (key: `Package.resolved`) and `~/.npm` (key: `package-lock.json`) to keep jobs fast.
- **Merging.** Turn on GitLab's *Pipelines must succeed* setting for `main` once the pipeline has passed on `main` once.

## 6. Design Decisions

| Decision | Alternatives Considered | Reason |
|----------|-------------------------|--------|
| Native SwiftUI app | Flutter or React Native (could be edited and run on Android emulators on Windows) | The spec targets iOS only (Android and web are out of scope) and leans on iOS features: share sheet, EventKit, VoiceOver, Dynamic Type. A cross-platform framework still needs a Mac to build for iOS, so it wouldn't remove the Mac requirement. T-01 already starts a SwiftUI project. |
| Split pure logic into the `OverlapCore` Swift package | Keep everything in the Xcode app target | Lets Windows teammates write and test real features with `swift test`, and keeps the most important logic (merging, ranking) fast to unit-test. |
| Firebase (Auth + Firestore) | Supabase, CloudKit, a custom REST server | Firestore gives live listeners (AC-11) and an offline cache (AC-12, QR-04) for free. CloudKit can't be developed or tested from Windows. Already chosen in plan.md (T-13). |
| Store only free slot indices | Store copies of calendar events, or busy slots | Satisfies AC-14 by design: event details never leave the phone. One meaning for `slots` keeps merging simple. |
| One shared Session screen for hosts and participants | Separate grids on Start Session and Join Session (as plan.md T-10 and T-11 describe) | One grid component to build, test, and make accessible. |
| Grid in the host's time zone, built from wall-clock components | Store absolute UTC slot times; show each participant their local time | Simple and correct across DST. Showing local times per participant can come later. **(proposed)** |
| Join by blind `arrayUnion`, with rules that allow adding only yourself | Cloud Function to join; open read access to sessions | No server code needed, and non-participants still can't read sessions. |
| Unconfirmed toggles saved locally in `UserDefaults` | Write every toggle to Firestore | Others see only confirmed availability (AC-10), and toggles survive force-quit and offline (QR-04). |
| `NWPathMonitor` for offline state | Firestore `isFromCache` | `isFromCache` is also true when online, for example right after launch. |
| Day-list layout at accessibility text sizes | Shrink the grid | Keeps 48 pt targets and unclipped text (AC-16, QR-03). |
| Custom URL scheme for invite links | Universal links (`https://…`) | Universal links need a paid developer account and a hosted website. The invite always includes the code as plain text. **(proposed)** |
| M2 availability as one `availability/{uid}` document per account, keyed by date (T-17) | Session subcollections now; one document per day | Sessions are out of scope for M2. One document per account means one listener for your own marks and one list query for Compare. |
| Root availability is private after T-19 | Original M2 collection-wide reads | Preserves the merged privacy policy. The older Compare query is blocked until sharing and its queries are implemented consistently. |

The personal Calendar saved notice says "Saved to your account." It does not promise that
other accounts can compare these private marks; sharing through a session uses its separate grid.
| Fall back to fake availability when Firebase isn't configured (T-17) | Crash or show an error | Matches T-14's startup rule (no `GoogleService-Info.plist` means no Firebase), and keeps the Compare screen usable in UI tests with `-useFakeServices`. |
| Don't migrate M1 mock sessions to Firestore (M3) **(proposed)** | Upload each phone's saved `PlanningSession`s on first launch | They're demo data on one phone, with mock participants who have no accounts. Migrating would need a second data model for one release. |
| Keep the Calendar tab and `availability/{uid}` separate from session availability through M3 **(proposed)** | Copy Calendar marks into each session; drop the Calendar tab | Sessions are the M3 priority. Pre-filling a session from the Calendar tab can be added later, the way calendar import (AC-17) is. |
| GitLab CI on Linux for Core, format, and rules; iOS build only on a macOS runner (T-23) **(proposed)** | Run everything by hand; a hosted macOS CI service | The course GitLab provides Linux runners. The Linux jobs cover the code Windows teammates write. A paid macOS service isn't needed for a class project. |
| Deploy Firestore rules from a manual pipeline job (T-23) | Deploy from a laptop with `firebase deploy`; deploy automatically on every merge | A manual job on `main` deploys only reviewed rules that passed their tests, and records who deployed and when. Automatic deploys could change live rules in the middle of a demo. |
| Push notifications for AC-15 | FCM push or local notifications | FCM selected for T-33 under GitLab #23. See [§4.5](#45-notifications-ac-15) for implementation and deployment prerequisites. |

## 7. Answers to spec's open questions (proposed)

These are defaults so implementation can start. Move each one into [spec.md](./spec.md) once the team agrees.

| Spec Open Question | Proposed Default |
|--------------------|------------------|
| Do invitees need an account? | Yes, a full account. A guest join can be added later without changing the data model, using Firebase anonymous auth. |
| Grid size and range | 30-minute slots, 8:00 AM to 10:00 PM, 7 days from a start date the host picks. `GridSpec` already supports 15 or 60 minutes, other hours, and 1 to 14 days, if the team wants these choices in the UI later. |
| Which calendars can be imported? | Whatever is on the iPhone through EventKit (T-25a). That includes Google and Microsoft accounts the user has added in iOS Settings. Connecting Google Calendar and Outlook directly, for people who haven't added those accounts to iOS, is an M4 stretch goal (T-25b, T-25c, decided Nov 19). Those connections read busy times only and keep sign-in tokens in the Keychain, never in Firestore; their design is added here before either starts. |
| What happens after the final time passes? | The session drops off Upcoming Events once its last day has passed. Data is kept; no history screen for now. |
| Participant limit | 200 per session, enforced by the security rules. |
| Event length for recommendations | One slot (30 minutes). Ranking blocks of several adjacent slots is a possible M4 improvement. |
