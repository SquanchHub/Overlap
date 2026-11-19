<img src="./docs/assets/icon/Team_Calendar_Icon.png" alt="Overlap" width="96">

# Overlap

An app to help people organize busy schedules together

**Start here:** [INDEX](./INDEX.md)

Overlap is an iOS app for informal groups (friend groups, student clubs, project teams) who need to find a meeting time without shared scheduling software. A host starts a session and invites others with a code or through the share sheet. Everyone marks when they're free on a shared weekly grid, and Overlap shows where the group's availability overlaps and suggests the best times. Full requirements are in [spec.md](./spec.md).

## Team

| Name | Wisc Email |
|------|------------|
| Arsalan Ahmad | ahmad34@wisc.edu |
| Kush Arora | ksarora@wisc.edu |
| Vincent Zhou | vzhou2@wisc.edu |
| Zachary Fitzpatrick | zrfitzpatric@wisc.edu |

**Milestone roles:** [docs/ROLES.md](./docs/ROLES.md)

## Repository Layout

Project documents are at the root of this repository. All app source code is in the `code/` folder.

```
README.md, INDEX.md, spec.md, design.md, plan.md
docs/                 Supporting documents and assets
code/                 App source code
  Overlap.xcodeproj   Xcode project (macOS only)
  Overlap/            iOS app: SwiftUI views, ViewModels, services
  OverlapTests/       App unit tests
  OverlapUITests/     UI tests
  OverlapCore/        Swift package with shared logic (builds on macOS and Windows)
  firebase/           Firestore rules, rules tests, Cloud Functions
```

The app and shared calendar/session models are in `code/`. Some M3 service and test-target work remains active in plan.md. See [design.md](./design.md#5-tech-stack) for why the code is split this way.

## Setup

Overlap is a native iOS app, so **building and running the app requires a Mac with Xcode**. Teammates on Windows work on the `OverlapCore` package and the Firebase backend in VS Code (see [Windows](#windows-vs-code) below).

| Item | Detail |
|------|--------|
| Development tools | Xcode 16 or later (macOS); VS Code with the Swift extension (Windows) |
| Language and SDK | Swift 6 with the iOS SDK; SwiftUI |
| Target platform | iOS 17.0 or later, iPhone simulator or physical iPhone |
| Backend | Firebase (Authentication, Cloud Firestore; Cloud Functions and Cloud Messaging for notifications, proposed) |

### macOS (Xcode)

1. Clone this repository, using the **Clone** button on its GitLab page to copy the URL: `git clone [repository URL]`
2. Ask a teammate for the project's `GoogleService-Info.plist` and put it in `code/Overlap/`. It is listed in `.gitignore`. **Never commit API keys or Firebase config files.**
3. Open `code/Overlap.xcodeproj` in Xcode. Xcode downloads the Swift packages (Firebase) on first open.
4. Select the **Overlap** scheme and an iPhone simulator, then click **Run** (⌘R).

### Windows (VS Code)

The iOS app can't be built or run on Windows. You can build and test `OverlapCore` and work on the Firebase backend.

1. Install the [Swift toolchain for Windows](https://www.swift.org/install/windows/) (Swift 6 or later), and [VS Code](https://code.visualstudio.com/) with the **Swift** extension (publisher: swiftlang).
2. Clone the repository, then open the `code/OverlapCore/` folder in VS Code.
3. For backend work, install [Node.js](https://nodejs.org/) 24.12 or later, Java (required by the Firebase emulators), and the Firebase CLI: `npm install -g firebase-tools`.
4. To see your changes in the app, ask a Mac teammate to run your branch, or use a CS lab Mac.

## Checks

Run these commands from the `code/` folder. The simulator build and Swift package tests are available.
The shared `Overlap` scheme runs `OverlapTests` and `OverlapUITests` through `xcodebuild test`.
Its Test action selects fake services; normal Run launches use the configured Firebase backend.

| Check | Command | Runs On |
|-------|---------|---------|
| Build | `xcodebuild -project Overlap.xcodeproj -scheme Overlap -destination 'generic/platform=iOS Simulator' build` | macOS |
| App and UI tests | `xcodebuild -project Overlap.xcodeproj -scheme Overlap -destination 'platform=iOS Simulator,name=<iPhone simulator name>' test` (list names with `xcrun simctl list devices available`) | macOS |
| Unit tests (`OverlapCore`) | `swift test --package-path OverlapCore` | macOS, Windows |
| Firestore rules tests | `cd firebase && npm install && firebase emulators:exec --only firestore --project demo-overlap "npm test"` | macOS, Windows |
| Format | `swift format lint --recursive Overlap OverlapCore` | macOS, Windows |

The root-level native test command and runner requirements for T-23 are in the
[CI handover](./docs/TESTING.md#t-24-handover-to-t-23-native-test-command).

To confirm the app meets its requirements, check the acceptance criteria in [spec.md](./spec.md). Record results in [docs/TESTING.md](./docs/TESTING.md).

Calendar state and device-store tests run separately with `swift test --package-path code` on macOS. This compiles the production logic without UIKit or Firebase. Continue running the Core checks and the Xcode simulator build for app changes.
