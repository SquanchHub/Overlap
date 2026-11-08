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

When an authenticated Firebase user has local sessions created by the earlier email-based account store, replace that user's matching host and participant IDs with the authenticated UID and save the updated sessions. Other participants' IDs and availability remain unchanged.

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
    var notifications: NotificationService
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
| Password field | `login.password` | `SecureField`, `.textContentType(.password)`. One form serves both actions, so this doesn't use `.newPassword`; strong-password suggestions are not offered. |
| **Sign In** button | `login.signIn` | Disabled while loading or when either field is empty |
| **Sign Up** button | `login.signUp` | Same enable rule |
| Error text | `login.error` | Shown below the buttons when `errorMessage != nil` |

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
| **Sign Out** | `home.signOut` | Toolbar button |

Each row shows:
- the event name;
- the date range, such as "Oct 28 – Nov 3";
- a "Host" label if the current user is the host;
- **if a final time is set**, "Final: Tue Oct 28, 3:00 PM" (AC-15).

**Filtering and sorting** use `SessionList.upcoming(_:now:)` from `OverlapCore`:
- **Upcoming** means `now` is before the end of `grid.lastDayInterval()`. Older sessions stay in Firestore but aren't listed (see [§7](#7-answers-to-specs-open-questions-proposed)).
- **Sort order:** by `grid.startDate` ascending, then by `createdAt` ascending.

`HomeViewModel` also passes every session it receives to `notifications.sessionUpdated(_:currentUserID:)`, so notification option B covers all of the user's sessions, not only the one on screen.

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

From top to bottom:

1. **Header.**
   - The event name, and "Host" if the current user is the host.
   - "N of M responded". N is the number of participants who have confirmed at least once; M is the number of participants.
   - If the session's time zone differs from the device's, a note: "Times are shown in Central Time (Chicago)". It uses the `TimeZone` localized name and the city from the IANA identifier.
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
6. **Bottom bar** (My Times mode):
   - **Import from Calendar** (`session.import`), for AC-17.
   - **Confirm** (`session.confirm`), for AC-09. It is enabled when the draft differs from the last confirmed selection, or when the user has never confirmed (confirming an empty selection is allowed and means "I'm not free at any of these times").
   - A status line (`session.status`), from `SyncStatus.derive` in `OverlapCore`. The first rule that matches wins:
     1. No availability document yet → "Not confirmed yet"
     2. Draft differs from the confirmed slots → "Unconfirmed changes"
     3. Own document `hasPendingWrites` → "Saved on this phone. It will sync when you're back online."
     4. Otherwise → "Saved"
7. **Offline banner** (`session.offline`): "You're offline. Your changes are saved on this phone."
8. **Calendar note** (`session.calendarNote`): if calendar access was denied, show "Calendar access is off. You can still mark your times by hand." as plain text, not an alert (AC-17 requires no error).

**Picking a final time (host only, AC-15):** either tap **Pick** on a recommendation, or tap a cell in Group mode. Both set `pendingFinalSlot` and open a `confirmationDialog`: "Set the final time to Tue Oct 28, 3:00–3:30 PM?", with **Set Final Time** and **Cancel**.
- The host can change the final time later the same way.
- Slots that have already started (`interval.start < now`) can't be picked; they are drawn dimmed in Group mode.
- Non-hosts' Group cells aren't tappable.

### 2.3 Availability Grid

**Layout (standard text sizes):**
- A `ScrollView([.horizontal, .vertical])` containing a SwiftUI `Grid` with `horizontalSpacing: 8` and `verticalSpacing: 8`.
- The first row is day headers ("Tue" over "28"). The first column is time labels ("8:00 AM"), shown for every slot.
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

### 2.4 App Icon

| Item | Detail |
|------|--------|
| Concept | The icon depicts individuals being able to use a calendar together each with different times and colors, this fits the theme of mutual colaboration which is the point of the app|
| Colors | The primary colors would be white for the background, black for text/calendar structure, and blue and green for users, highlighting, or other miscellaneous purposes. |
| Source files | `docs/assets/icon/Team_Calendar_Icon.png` (1024 × 1024) |
| 512 × 512 PNG | `docs/assets/icon/icon.png` |
| Generated resources | `code/Overlap/Resources/Assets.xcassets/AppIcon.appiconset` (single 1024 × 1024 image; Xcode generates the other sizes) |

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
| `SessionViewModel` | `loadState: .loading \| .loaded \| .noAccess`, `session: Session?`, `isHost`, `mode: Mode`, `draft: Set<Int>`, `confirmed: Set<Int>?`, `syncStatus: SyncStatus`, `group: GroupAvailability`, `recommendations: [Recommendation]`, `isOnline`, `calendarAccessDenied`, `pendingImport: Set<Int>?`, `pendingFinalSlot: Int?`, `errorMessage` | `start()`, `cellTapped(slot:)`, `confirmTapped()`, `importTapped()`, `confirmImportReplace()`, `cancelImportReplace()`, `pickTapped(slot:)`, `confirmFinalSlot()`, `cancelFinalSlot()` |

`enum Mode { case mine, group }` lives in the app target. `SyncStatus` lives in `OverlapCore` ([§5.2](#52-overlapcore-api)).

**`SessionViewModel` behavior:**
- **Listening.** `start()` subscribes to `sessions.session(id:)`, `availability.availability(sessionID:)`, and `connectivity.updates()`. On every update, it recomputes `group` with `GroupAvailability.combine` and `recommendations` with `Recommender.recommend` (from `OverlapCore`).
- **Loading.** `loadState` stays `.loading` until both the first session value and the first availability snapshot have arrived. Then:
  - `confirmed` is set from the user's own availability document, if there is one.
  - `draft` is set to `drafts.load(...)` if a saved draft exists; otherwise to the confirmed slots; otherwise to empty.
  - `mode` is set as described in [§2.2](#22-screens).

  A permission-denied error from the session stream sets `.noAccess`.
- **Later changes to your own document** (for example, a confirm from your other device): update `confirmed`. If the draft equaled the *old* confirmed slots (no unconfirmed changes), set `draft` to the new confirmed slots too; otherwise leave the draft alone.
- **Toggling.** `cellTapped(slot:)`, in My Times mode, toggles the slot in `draft` and immediately calls `drafts.save(...)`. Unconfirmed toggles then survive a force-quit or going offline (QR-04).
- **Confirming.** `confirmTapped()` calls `availability.confirm(...)`, then `drafts.clear(...)`, then sets `mode = .group`.
  - `source` is `.calendar` if an import was applied since the last confirm, even if the user edited cells afterwards; otherwise `.manual`.
  - It does **not** wait for the server; see [§4.6](#46-offline-and-persistence-ac-12-qr-04).
- **Importing.** `importTapped()` runs the import flow ([§4.4](#44-flows)).
  - If the draft is empty, it applies the result directly.
  - Otherwise it stores the result in `pendingImport`, which shows the replace dialog. `confirmImportReplace()` applies `pendingImport`; `cancelImportReplace()` clears it.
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

**Meaning of the availability fields:**
- **A document exists only after the user's first Confirm.** "Confirmed participants" (AC-10, AC-13) means participants who have an availability document.
- **`slots` always lists the times the user is free.** Calendar import works out busy times on the device and turns them into free slots before anything is saved ([§4.4](#44-flows)). Busy times and event details are never uploaded (AC-14).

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
          && g.timeZoneID is string && g.startDate is string
          && g.dayCount is int && g.dayCount >= 1 && g.dayCount <= 14
          && g.slotMinutes in [15, 30, 60]
          && g.dayStartMinute is int && g.dayEndMinute is int
          && g.dayStartMinute >= 240 && g.dayStartMinute < g.dayEndMinute && g.dayEndMinute <= 1440;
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
        && request.resource.data.code.size() == 6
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
5. After the transaction succeeds, the ViewModel calls `notifications.requestPermissionIfNeeded()`.

**Join a session (AC-07, AC-08):**
1. `JoinSessionViewModel` calls `SessionCode.normalize(input)`, which uppercases the input and removes spaces and dashes. If it returns `nil`, show "No session found with that code." without a network call. Only normalized codes are passed to the service.
2. If offline, show the offline join error.
3. `sessions.joinSession(code:)` gets `sessionCodes/{code}` with `source: .server`. If it doesn't exist, it throws `SessionError.notFound`.
4. It calls `updateData(["participantIds": FieldValue.arrayUnion([uid])])` on `sessions/{sessionId}`. If that fails with permission denied, it throws `SessionError.full`. The code lookup already proved the session exists, so the 200-participant limit is the only rule a valid join can break.
5. It reads `sessions/{sessionId}` and returns the `Session`. The ViewModel sets `joinedSessionID`, and the view navigates ([§2.1](#21-navigation)).
6. The ViewModel calls `notifications.requestPermissionIfNeeded()`.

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
3. `BusySlots.freeSlots(busy: intervals, grid:)` from `OverlapCore` returns all slots minus the ones that overlap any busy interval.
4. If the draft isn't empty, confirm first: "Replace your current selection with your calendar?" Then set `draft` to the result and mark the source as `.calendar`. Nothing is uploaded until the user taps **Confirm**.

> **Note for spec.md:** AC-17 says busy events are "pre-marked as unavailable". This design goes one step further: every slot that *isn't* busy is pre-marked as available. If the team agrees, update AC-17's wording to match.

**Pick the final time (AC-15):** the host calls `sessions.setFinalSlot(sessionID:slot:onError:)`, which runs `updateData(["finalSlot": slot, "finalizedAt": FieldValue.serverTimestamp()])` **without awaiting its completion**, like Confirm. Offline, the change is queued and sent on reconnect. If the server later rejects the write, the completion handler sets `errorMessage` through a callback on the main actor. Every device sees the change through its listeners. The Home row and the Session banner show the time, and notifications go out as described in [§4.5](#45-notifications-ac-15).

**Add to Calendar:** this button is shown only when `finalSlot` is set. It presents `EKEventEditViewController` through a `UIViewControllerRepresentable`, with a new `EKEvent`:
- `title`: the session name;
- `startDate` and `endDate`: from `grid.interval(of: finalSlot)`;
- `notes`: "Scheduled with Overlap".

On iOS 17 and later, Apple's event editor runs outside the app and needs **no calendar permission**. Calendar import still needs full access.

### 4.5 Notifications (AC-15)

The app uses a `NotificationService` protocol, so either option below can be swapped in without touching ViewModels. **The team must choose one before M4** (see [§6](#6-design-decisions)).

- **Option A (recommended): push through FCM.**
  - **Server side:** a Cloud Function `onSessionFinalized` (2nd gen, TypeScript, `onDocumentUpdated("sessions/{sessionId}")`) runs when `finalSlot` changes to a non-null value. It reads `users/{uid}.fcmTokens` for every participant except the host. It sends one message with title "<event name> is scheduled" and body "Tue, Oct 28, 3:00 PM", formatted with `Intl.DateTimeFormat` in `grid.timeZoneID`. It removes tokens that come back as unregistered.
  - **App side:** after sign-in, the app registers for remote notifications. It adds the FCM token to `users/{uid}.fcmTokens` with `arrayUnion`.
  - **Requires** a paid Apple Developer Program account (for an APNs key), and the Firebase Blaze plan (for Cloud Functions).
- **Option B (free): local notifications.**
  - When a session listener sees `finalSlot` set, the user isn't the host, and the session ID isn't in the `notifiedSessionIDs` set in `UserDefaults`, schedule a `UNNotificationRequest` right away, then record the ID.
  - **Limitation:** Firestore listeners don't run while the app is in the background, so this only notifies while the app is open, or the next time it's opened. That falls short of AC-15's "every participant receives a notification".

**Both options:** ask for notification permission (`UNUserNotificationCenter.requestAuthorization`) the first time the user creates or joins a session, not at launch.

### 4.6 Offline and persistence (AC-12, QR-04)

- **Cache.** Firestore's persistent cache is turned on at launch (`settings.cacheSettings = PersistentCacheSettings()`). Sessions and availability are shown from the cache after a relaunch, even offline (AC-12).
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
    Views/                      Login/, Home/, StartSession/, JoinSession/, Session/ (SessionView, GridView, DayListView, SlotCell, AddToCalendarButton),
                                Calendar/ (proposed: CalendarView, CalendarMonthView, CalendarDayStrip, CalendarDayCell, DaySlotsView, CalendarDayBadge, SlotState, SlotRow)
    ViewModels/                 One file per ViewModel in §3
    Services/
      Protocols/                The protocols in §5.4, plus AppServices
      Firebase/                 FirebaseAuthService, FirestoreSessionService, FirestoreAvailabilityService
      Device/                   EventKitCalendarService, NWConnectivityMonitor, UserDefaultsDraftStore, notification services
      Fake/                     In-memory versions of every service, with sample data
    Resources/                  Assets.xcassets, Localizable.xcstrings, Info.plist entries
    GoogleService-Info.plist    Not committed (in .gitignore)
  OverlapTests/                 ViewModel tests using the fake services
  OverlapUITests/               XCUITest flows, launched with -useFakeServices
  OverlapCore/
    Package.swift               swift-tools-version 6.0; platforms [.iOS(.v17), .macOS(.v14)] (ignored on Windows); no dependencies
    Sources/OverlapCore/
      Models/                   Session, Availability, GridSpec, CalendarDate, CalendarMonth
      Logic/                    GroupAvailability, Recommender, SessionCode, BusySlots, MonthGrid, CalendarSlots, DayMarksStore
    Tests/OverlapCoreTests/
  firebase/
    firebase.json               Firestore rules path; emulator ports (Firestore 8080, UI 4000)
    .firebaserc                 Default project: demo-overlap for now; replace with the team's real Firebase project ID before deploying
    package.json                Dev dependencies: vitest, @firebase/rules-unit-testing, firebase; "test": "vitest run"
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
- Skip slots with `freeCount == 0`, and slots whose start is before `now` (a slot that has already started counts as past).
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

### 5.3 Minimum tests per area

| Area | Must cover |
|------|------------|
| `GridSpec` | Default sizes (28 per day, 196 total); index ↔ position round-trip; `interval(of:)` in a non-UTC zone; a DST-change week keeps the same wall-clock times; `slots(overlapping:)` at the edges (an interval ending exactly at a slot start doesn't overlap it); `isValid` |
| `GroupAvailability` | Counts add up across participants (AC-10); outsiders, out-of-range indices, and duplicates are ignored; responded vs participant counts |
| `Recommender` | Fewer than 2 responded → empty; ordering and tie-break; past slots and zero-count slots excluded; limit of 3 |
| `SessionCode` | Generated codes use only the alphabet and are 6 characters (use a seeded generator in tests); normalize accepts `"k7m q2x"` and `"K7M-Q2X"`, and rejects `"O0O0O0"` and 5- or 7-character input |
| `BusySlots` | A partial overlap marks the slot busy; events outside the grid are ignored; `freeSlots` is the complement |
| `SyncStatus`, `HeatLevel`, `SessionList`, `InviteLink` | Every rule order and bucket boundary; past sessions dropped and sort order; URL round-trip; wrong scheme, host, or missing code → `nil` |
| Firestore rules | The create transaction (session + code) succeeds for the host, and fails for a code doc pointing at someone else's session or with a mismatched code; the Home `arrayContains` query succeeds; joiner can add only themselves; duplicates rejected; participant can't remove others; only host sets `finalSlot`, and only in range; can't write another user's availability; non-participant can't read; `sessionCodes` can't be listed |
| ViewModels | Draft loads only after both first snapshots; confirm writes the draft and clears it; draft survives a new ViewModel; remote confirm updates the draft only when there are no unconfirmed changes; import replaces a non-empty draft only after confirmation; host-only pick; past slots can't be picked |
| UI (XCUITest) | Sign up → Home; start → code shown; join with valid and invalid codes; toggle and confirm |

### 5.4 Service protocols (app target)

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
    func sessionsForCurrentUser() -> AsyncThrowingStream<[Session], Error>
    func session(id: String) -> AsyncThrowingStream<Session, Error>
    func createSession(name: String, grid: GridSpec) async throws -> Session
    func joinSession(code: String) async throws -> Session    // code is already normalized; throws SessionError
    func setFinalSlot(sessionID: String, slot: Int, onError: @escaping @Sendable @MainActor (Error) -> Void)
                                                              // not async: write goes to the cache; onError if the server rejects it
}

struct AvailabilitySnapshot: Sendable {
    var availabilities: [Availability]
    var ownHasPendingWrites: Bool
}

protocol AvailabilityService: Sendable {
    func availability(sessionID: String) -> AsyncThrowingStream<AvailabilitySnapshot, Error>
    func confirm(sessionID: String, slots: Set<Int>, source: Availability.Source) throws  // not async: write goes to the cache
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

protocol NotificationService: Sendable {
    func requestPermissionIfNeeded() async
    func sessionUpdated(_ session: Session, currentUserID: String)  // option B schedules here; option A does nothing
}

enum SessionError: Error { case notFound, offline, full, codeGenerationFailed }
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
- **Why synchronous and not `Sendable`:** marks stay on the device until T-17, so reads and writes are local and run on the main actor.
- **Temporary wiring:** until `AppServices` exists, `CalendarView` builds its own store (an `InMemoryDayMarksStore` by default). Move the store into `AppServices` when it arrives.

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
| Push notifications for AC-15 **(open)** | (A) FCM push via Cloud Function; (B) local notifications | A meets AC-15 but needs a paid Apple Developer account ($99/yr, or university program access) and the Firebase Blaze plan. B is free but only notifies while the app is open. **Team decision needed before M4.** |

## 7. Answers to spec's open questions (proposed)

These are defaults so implementation can start. Move each one into [spec.md](./spec.md) once the team agrees.

| Spec Open Question | Proposed Default |
|--------------------|------------------|
| Do invitees need an account? | Yes, a full account. A guest join can be added later without changing the data model, using Firebase anonymous auth. |
| Grid size and range | 30-minute slots, 8:00 AM to 10:00 PM, 7 days from a start date the host picks. `GridSpec` already supports 15 or 60 minutes, other hours, and 1 to 14 days, if the team wants these choices in the UI later. |
| Which calendars can be imported? | Whatever is on the iPhone through EventKit. That includes Google and Microsoft accounts the user has added in iOS Settings. |
| What happens after the final time passes? | The session drops off Upcoming Events once its last day has passed. Data is kept; no history screen for now. |
| Participant limit | 200 per session, enforced by the security rules. |
| Event length for recommendations | One slot (30 minutes). Ranking blocks of several adjacent slots is a possible M4 improvement. |
