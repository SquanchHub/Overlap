# Design

**Owns:** how the UI, state, and storage work together to meet the acceptance criteria in [spec.md](./spec.md).
**Does not own:** required behavior (see [spec.md](./spec.md)); tasks and schedule (see [plan.md](./plan.md)).

**Due:** M2 · Update whenever the structure of the app changes.

[Back to INDEX](./INDEX.md)

---

> **Status: draft proposal.** The team has not yet agreed on this. Items marked **(proposed)** need a team decision; record the outcome in [§6 Design Decisions](#6-design-decisions).

## 1. Architecture Overview

Overlap is a native iOS app (SwiftUI, MVVM) backed by Firebase. The code has two parts, so that teammates on Windows can work on and test real app logic without Xcode:

- **`OverlapCore`**: a plain Swift package with no UI or Apple-only frameworks. It holds the data models, grid math, availability merging, and recommendation ranking. It builds and tests on macOS **and** Windows.
- **`Overlap` app target**: SwiftUI screens, ViewModels, and the *services* that talk to Firebase, EventKit, and the share sheet. It builds only in Xcode on a Mac.

```mermaid
flowchart LR
    subgraph App["Overlap app (Xcode, macOS only)"]
        UI[SwiftUI Screens] -->|user events| VM[ViewModels]
        VM -->|UI state| UI
        VM --> S[Services]
    end
    subgraph Core["OverlapCore package (macOS + Windows)"]
        M[Models]
        L[Grid math, merging, ranking]
    end
    VM --> L
    S --> M
    S --> Auth[Firebase Auth]
    S --> FS[(Cloud Firestore)]
    S --> EK[EventKit: on-device calendar]
    FS --> CF[Cloud Functions] --> FCM[Firebase Cloud Messaging]
```

**Rules:**
- ViewModels never import Firebase or EventKit directly. They call service **protocols** (for example, `SessionService`), so the M1 mock data and unit tests can swap in fake services.
- Anything that can be written as pure logic (inputs in, result out) goes into `OverlapCore`, not into a ViewModel.

## 2. UI

| Screen | Purpose | Acceptance Criteria Supported |
|--------|---------|-------------------------------|
| Login / Sign Up | Create an account or sign in with email and password | AC-01, AC-02 |
| Home | Start or join a session; see Upcoming Events | AC-03, AC-04, AC-12 |
| Start Session | Name the event, see the session code, send invites | AC-05, AC-06 |
| Join Session | Enter a session code | AC-07, AC-08 |
| Session (availability grid) | Mark and confirm your own availability; see combined counts and recommendations; host picks the final time | AC-09 to AC-11, AC-13 to AC-15, AC-17 |

**Navigation:** a single `NavigationStack` rooted at Home, shown only when signed in. Invite links open the Join flow directly.

```mermaid
flowchart LR
    L[Login] --> H[Home]
    H --> S[Start Session] --> G[Session Grid]
    H --> J[Join Session] --> G
    H -->|tap upcoming event| G
    Link[Invite link overlap://join?code=…] --> J
```

**Wireframes:** [Link to Figma, or images in `docs/wireframes/`]

**Accessibility (AC-16, QR-01 to QR-03):** use SwiftUI's built-in text styles (Dynamic Type) everywhere; grid cells show a symbol and a count, not just color; every cell has an `accessibilityLabel` such as "Tuesday 3:00 PM, available, 4 of 6 free". At large text sizes the grid scrolls horizontally rather than shrinking cells below 48 × 48 pt.

### App Icon

| Item | Detail |
|------|--------|
| Concept | [What the icon depicts and how it relates to the app] |
| Colors | [Primary and background colors, matching the app theme] |
| Source files | `docs/assets/icon/Team_Calendar_Icon.png` (1024 × 1024) |
| 512 × 512 PNG | `docs/assets/icon/icon.png` |
| Generated resources | `code/Overlap/Assets.xcassets/AppIcon.appiconset` (single 1024 × 1024 image; Xcode generates the other sizes) |

## 3. State

ViewModels use the Observation framework (`@Observable`, iOS 17+).

| State Holder | UI State It Exposes | Events It Handles |
|--------------|---------------------|-------------------|
| `AuthViewModel` | signed-in user, error message, loading flag | sign up, sign in, sign out |
| `HomeViewModel` | upcoming sessions (live), empty state | start session, join session, open session |
| `StartSessionViewModel` | event name, generated code, invite message | name changed, create tapped |
| `JoinSessionViewModel` | code text, error message | code changed, join tapped, invite link opened |
| `SessionGridViewModel` | grid slots, my selection, combined counts, top 3 recommendations, offline flag, final time | cell toggled, confirm tapped, import calendar, pick final time |

## 4. Storage and Data

**Data model (Cloud Firestore):**

| Entity | Firestore Path | Key Fields | Source |
|--------|----------------|------------|--------|
| `User` | `users/{uid}` | `displayName`, `email`, `fcmTokens` | Sign up |
| `Session` | `sessions/{sessionId}` | `name`, `code`, `hostId`, `participantIds`, `startDate`, `dayCount`, `slotMinutes`, `dayStartHour`, `dayEndHour`, `finalSlot?`, `createdAt` | Host |
| `Availability` | `sessions/{sessionId}/availability/{uid}` | `slots` (array of free slot indices), `confirmedAt`, `source` (`manual` / `calendar`) | Each participant |
| Code lookup | `sessionCodes/{code}` | `sessionId` | Created with the session |

**How the data model meets the spec:**
- **Slots as indices.** A session's grid is `dayCount × slotsPerDay` slots, numbered from 0. `OverlapCore` converts between slot index and date/time, and merges everyone's `slots` arrays into counts (AC-10) and rankings (AC-13). This logic is pure and unit-tested on any platform.
- **Privacy by design (AC-14).** Calendar import runs on the device: EventKit events become a list of busy slot indices, and only those indices are uploaded. Event titles, locations, and notes never leave the phone.
- **Live updates (AC-11).** The grid listens to the `availability` subcollection with Firestore snapshot listeners, so other people's changes appear within about a second.
- **Persistence and offline (AC-12, QR-04).** Firestore's on-device cache keeps sessions available after relaunch and queues writes while offline; the grid shows an offline banner using the listener's `isFromCache` metadata.
- **Session codes.** Six characters from an unambiguous alphabet (no `0/O`, `1/I/L`). Codes are created in a transaction on `sessionCodes/{code}` so two sessions can never share one (AC-08 then becomes a single document lookup).
- **Security rules.** Only participants can read a session; each user can write only their own `availability/{uid}` document; only the host can set `finalSlot`.

**External APIs:**

| API | Purpose | Notes |
|-----|---------|-------|
| Firebase Authentication | Email/password accounts (AC-01 to AC-03) | Free tier is enough. |
| Cloud Firestore | Sessions and availability, live sync, offline cache | Free tier: 50k reads/day; keep listeners scoped to one session. |
| Cloud Functions + Firebase Cloud Messaging | Push "final time picked" to participants (AC-15) | **Needs an APNs key, which requires a paid Apple Developer Program membership.** See §6. Cloud Functions also needs the Firebase Blaze (pay-as-you-go) plan. |
| EventKit | Read busy times (AC-17); add the chosen event to the user's calendar | Read needs full calendar access; adding an event works with write-only access. |
| Share sheet (`ShareLink`) | Send the invite message with code and link (AC-06) | — |

## 5. Tech Stack

Libraries and frameworks the app uses. Development tools, language, and SDK versions are listed in the [README](./README.md#setup).

| Purpose | Technology |
|---------|------------|
| UI | SwiftUI |
| Navigation | `NavigationStack` with typed navigation paths |
| State | MVVM with `@Observable` ViewModels (Observation framework) |
| Shared logic | `OverlapCore` Swift package (Swift Package Manager) |
| Accounts | Firebase Authentication (email/password) |
| Database, sync, offline | Cloud Firestore (Firebase iOS SDK via Swift Package Manager) |
| Notifications | Firebase Cloud Messaging, triggered by a Cloud Function (TypeScript) **(proposed)** |
| Calendar | EventKit |
| Invites | `ShareLink`; custom URL scheme `overlap://join?code=…` |
| Tests | Swift Testing for `OverlapCore` and ViewModels; XCUITest for UI flows; Firebase Emulator Suite for security rules |
| Formatting | `swift format` (ships with the Swift toolchain on both macOS and Windows) |

**Proposed layout of `code/`:**

```
code/
  Overlap.xcodeproj
  Overlap/                 App target: Views/, ViewModels/, Services/, Assets.xcassets
  OverlapTests/            ViewModel tests (fake services)
  OverlapUITests/          XCUITest flows
  OverlapCore/             Swift package: Package.swift, Sources/, Tests/
  firebase/                firebase.json, firestore.rules, rules tests, functions/
```

### Working on Windows (VS Code)

Xcode and the iOS Simulator run only on macOS, so the two Windows teammates **cannot build or run the app**. They can still own real, tested parts of it:

| Work area | Tools on Windows | Examples |
|-----------|------------------|----------|
| `OverlapCore` logic | VS Code + Swift extension (swiftlang) + Swift toolchain for Windows; `swift build`, `swift test` | Slot/time conversion, merging counts (AC-10), ranking (AC-13), code generation and validation (AC-08), calendar busy-time → slot conversion (AC-17) |
| Firebase backend | VS Code + Node.js + Firebase CLI + Emulator Suite (needs Java) | `firestore.rules` and rule tests, the notification Cloud Function (AC-15) |
| Documents and testing | VS Code | spec, design, TESTING.md, manual test scripts |

Rules that keep the split working:
- `OverlapCore` must not import SwiftUI, UIKit, EventKit, or Firebase. Use only the Swift standard library and Foundation, so it compiles on Windows.
- Windows teammates never edit `Overlap.xcodeproj`. Use Xcode 16+ **folder-synced groups**, so adding a file to a folder doesn't change the project file.
- Add a `.gitattributes` with `* text=auto eol=lf`, so Windows checkouts don't convert files to CRLF line endings and create noisy diffs in Swift and Xcode files.
- For UI work, Windows teammates pair with a Mac teammate (screen share) and test on the Mac teammate's simulator or a CS lab Mac. Every merge request that changes the app target is run on a Mac before merging.

## 6. Design Decisions

| Decision | Alternatives Considered | Reason |
|----------|-------------------------|--------|
| Native SwiftUI app | Flutter or React Native (could be edited and run on Android emulators on Windows) | The spec targets iOS only (Android and web are out of scope), and leans on iOS features: share sheet, EventKit, VoiceOver, Dynamic Type. A cross-platform framework still needs a Mac to build for iOS, so it wouldn't remove the Mac requirement. T-01 already starts a SwiftUI project. |
| Split pure logic into the `OverlapCore` Swift package | Keep everything in the Xcode app target | Lets Windows teammates write and test real features with `swift test`, and keeps the most important logic (merging, ranking) fast to unit-test. |
| Firebase (Auth + Firestore) | Supabase, CloudKit, a custom REST server | Firestore gives live listeners (AC-11) and an offline cache (AC-12, QR-04) for free; CloudKit can't be developed or tested from Windows, and can't sync with users outside Apple's ecosystem. Already chosen in plan.md (T-13). |
| Store availability as slot indices only | Store copies of calendar events | Satisfies AC-14 by design: private event details never reach the server. Smaller documents, simpler merging. |
| Custom URL scheme for invite links | Universal links (`https://…`) | Universal links need an Associated Domains entitlement (paid developer account) and a hosted website. The session code always works as a fallback. **(proposed)** |
| Push notifications for AC-15 **(open)** | (a) FCM push via Cloud Function; (b) local notification fired when the app sees `finalSlot` change | (a) works when the app is closed, but needs a paid Apple Developer account ($99/yr) and the Firebase Blaze plan. (b) is free but only notifies while the app is running or refreshing in the background. **Team decision needed before M4.** |
