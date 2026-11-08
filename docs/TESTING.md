# Testing

**Owns:** how each acceptance criterion is verified, and the latest results.
**Does not own:** the criteria themselves (see [spec.md](../spec.md)) or test commands (see [README](../README.md#checks)).

**Due:** M3 (started) · M4 (complete)

[Back to INDEX](../INDEX.md)

---

## Acceptance Criteria Verification

Refer to criteria by ID; do not restate them here. Every must-have criterion needs at least one entry.

| AC | Method | Test Name or Manual Steps | Last Result | Date |
|----|--------|---------------------------|-------------|------|
| AC-01 | Unit / Rules | `rules.test.ts` (Users can read and write their own user profile) | Pass (Emulator) | 2026-11-01 |
| AC-05 | Unit | `SessionTests.swift`, `GridSpecTests.swift`, `SessionCodeTests.swift` | Pass (Code) | 2026-11-01 |
| AC-06 | Unit | `InviteLinkTests.swift` | Pass (Code) | 2026-11-01 |
| AC-07 | Unit / Rules | `SessionCodeTests.swift`, `rules.test.ts` (Join session rules) | Pass (Emulator) | 2026-11-01 |
| AC-08 | Unit / Rules | `SessionCodeTests.swift`, `rules.test.ts` (Invalid join codes rejected) | Pass (Emulator) | 2026-11-01 |
| AC-12 | Unit | `SessionListTests.swift` | Pass (Code) | 2026-11-01 |

## Quality Requirements Verification

| QR | How It Was Checked | Last Result | Date |
|----|--------------------|-------------|------|
| Security | Firestore security rules emulator tests in `rules.test.ts` | Pass (Emulator) | 2026-11-01 |

## Devices and Configurations Tested

- Swift Package Manager (`swift test --package-path code/OverlapCore`)
- Firebase Firestore Emulator (`firebase emulators:exec --only firestore --project demo-overlap "npm test"`)

## Known Issues

- e.g. Known Issue Here
