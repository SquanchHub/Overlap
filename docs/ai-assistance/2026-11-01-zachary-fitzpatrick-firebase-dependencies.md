# Firebase iOS SDK Dependencies & Firebase Authentication

| Field | Detail |
|-------|--------|
| Date | 2026-11-01 |
| Student | Zachary Fitzpatrick |
| Assistant | Gemini |
| Tasks | T-14 |
| Branches and MRs | local only |

## What the Assistant Did

- Added the Swift Package Manager dependency for the official Firebase iOS SDK repository (`https://github.com/firebase/firebase-ios-sdk`) to `code/Overlap.xcodeproj/project.pbxproj`.
- Configured product dependencies for `FirebaseAuth`, `FirebaseFirestore`, and `FirebaseCore` in the `Overlap` target and linked them in the target's Frameworks build phase.

## What the Student Did

- Requested adding the official Firebase iOS SDK dependencies (`FirebaseAuth`, `FirebaseFirestore`, `FirebaseCore`).
- Directed connecting Firebase Authentication to `SessionStore`, `LoginView`, `OverlapApp`, and creating the `Services/Firebase/` authentication and profile handling files using Firebase `uid`.

## Verification

- Verified against `design.md` schema (§4.1) and flows (§4.4) for `users/{uid}` user creation and Auth errorCode mapping.
- Verified that `userID` now maps to Firebase Auth `uid` while preserving existing UI functionality.
- Not verified: building on macOS/Xcode environment and live Firebase backend verification.

## Follow-Ups

- Open the project in Xcode on macOS with `GoogleService-Info.plist` configured to test live authentication against Firebase backend.
