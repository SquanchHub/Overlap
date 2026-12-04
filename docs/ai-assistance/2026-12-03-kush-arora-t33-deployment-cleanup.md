# APNs key ignore and deployment notes

| Field | Detail |
|-------|--------|
| Date | 2026-12-03 |
| Student | Kush Arora |
| Assistant | OpenAI Codex |
| Tasks | T-33, T-34, T-35 |
| Branches and MRs | `chore/T-33-deployment-cleanup`, MR requested |

## What the Assistant Did

- Added the shared Git ignore rule for Apple private key files.
- Updated the testing log with the previously verified function and rules deployments.

## What the Student Did

- Set up Firebase billing and uploaded the development APNs key.
- Requested a separate cleanup merge request.

## Verification

- Confirmed Git ignores example `.p8` paths at the repository root and under `private/`.
- Used the prior verified Firebase deployment results for the testing log.
- End-to-end device results remain pending.

## Follow-Ups

- Complete the device checks recorded in the testing log.
