# T-29: Accessibility and UI consistency pass

| Field | Detail |
|-------|--------|
| Date | 2026-11-29 |
| Student | Vincent Zhou |
| Assistant | Claude Code (Claude Opus 5.5) |
| Tasks | T-29 (issue #25): AC-16, QR-01 to QR-03 |
| Branches and MRs | `feature/T-29-accessibility`, branched from `feature/T-25a-calendar-import` (T-25a has since merged into main). Pushed; the MR targets main. |

## What the Assistant Did

- **Tests first.** Wrote `ColorContrastTests` (the app's named colors at 4.5:1 or better in light, dark, and both high-contrast modes), `SessionCellStateTests` (each slot's text says what its look shows), and `AccessibilityAuditUITests`. The audit test visits every screen at the default size, the largest accessibility size, and in dark mode. On each screen it runs Xcode's accessibility audit, checks that every app button is at least 48 × 48 pt and at least 8 pt from the next one, and checks that tapping a text field's box focuses the field. The first run failed on contrast, small targets, clipped text, and Dynamic Type.
- **Contrast (AC-16).** Added the `SecondaryText` color (`Palette.secondaryInk`), which is at least 5.7:1 on the page and card backgrounds in every mode, and replaced every `.foregroundStyle(.secondary)` with it. Disabled buttons now show a gray card with a dashed border instead of fading with `.opacity`. Started Group slots fade only their fill and show a clock. Past rows on the Calendar tab are plain text instead of disabled buttons.
- **Touch targets (QR-03).** Added `tapTarget()` and used it on text buttons (See all, Invite, Copy, Add to Calendar, Pick, the password eye, Help, Account). Replaced the Session screen's segmented control with two 48 pt buttons (`session.mode.mine`, `session.mode.group`). Made the whole box of each text field focus the field.
- **Large text (AC-16).** At accessibility sizes, the Session screen scrolls as one page. Rows that used `ViewThatFits` switch from a row to a column by text size instead (`AdaptiveStack`), because the audit found that text inside `ViewThatFits` doesn't scale fully. The Calendar title now has its own line at every size, after the screenshots showed "November" breaking mid-word at the default size.
- **Color and VoiceOver (QR-01, QR-02).** A started Group slot's text and VoiceOver label add "already started". Decorative icons are hidden from VoiceOver. Guide steps read as one element each. "Overlap" on Home is a header.
- **Copy fix found along the way.** Compare said "You hasn't marked any times yet, so they count as not free." Added `CompareViewModel.noMarksNote(for:)`, a "You" version of the sentence, and a unit test.
- **Audit ignore rules,** each explained in the test and in `design.md` §2.3:
  - The 44 pt hit-region rule, replaced by the stricter 48 pt check.
  - Email addresses flagged as unreadable labels.
  - Text hidden on purpose because each slot already says it.
  - Contrast results for elements under a bar or off the screen.
  - In the spacing check, buttons partly under a bar (grid cells scrolled under the Session bottom bar overlapped Import and Confirm). The first version of this rule skipped nothing, because the cells sat wholly inside the 216 pt bar and were taken for the bar's own buttons; it now compares against the bar's button frames.
- **Test reliability.**
  - Each test sets the Appearance setting with a launch argument, because Dark carried over from one test into the next.
  - The audit waits until the screen stops moving.
  - Sign-up dismisses the password Save sheet until it's gone.
- Updated `SessionFlowUITests` and `LiveFirebaseFlowUITests` for the new mode buttons and the "already started" suffix.
- Recorded the rules in `design.md` §2.3 and the results in `docs/TESTING.md`, and added the branch to `plan.md`.

## What the Student Did

- Asked the assistant to work on T-29 after T-25a.
- Approved clearing Xcode's DerivedData when the laptop ran low on storage.
- Asked the assistant to automate the 8 pt spacing check after the MR description listed it as not verified.
- Still to do: review the code, run the VoiceOver walk-through, check grayscale with Color Filters on a device, and open the merge request after T-25a's.

## Verification

- `swift test --package-path OverlapCore`: 130 tests passed.
- Full `xcodebuild test` on the iPhone 18 Pro simulator: 143 unit tests passed. All 3 `AccessibilityAuditUITests` passed with 0 failures. One `SessionFlowUITests` case failed because slot 0 now ends in ", already started". The test was changed to match, and the final run covers it.
- Final runs, after the Calendar header, the Compare note, and the session flow fix: 144 unit tests passed, the default-size audit passed, and all 8 `SessionFlowUITests` passed. A second case at line 290 also needed its check changed from `ENDSWITH` to `CONTAINS`. The opt-in `LiveFirebaseFlowUITests` got the same one-word change but was not run, because it uses the production Firebase project.
- 8 pt spacing check (added after the MR was described): all 3 `AccessibilityAuditUITests` passed with 0 failures, after a first run that failed only on grid cells under the Session bottom bar.
- `swift format lint`: no warnings on the new and changed files, except `Components.swift` (81 to 121) and `GuideView.swift` (53 to 54). Both already used 4-space indentation, and every one of their warnings is about indentation. They weren't reformatted, to keep the diff readable.
- The new `noMarksNote` unit test was written before the code but was not run while failing, because the simulator was busy with the full run.
- **Not verified:**
  - No VoiceOver walk-through on any screen (QR-02).
  - Grayscale was checked only on simulator screenshots of Session, Calendar, and Compare that were converted to gray, not with Color Filters on a device (QR-01).
  - Nothing was checked on a real device.

## Follow-Ups

- VoiceOver and Color Filters checks on a device (T-30).
- Reformat `Components.swift` and `GuideView.swift` to the project's 2-space style in a separate formatting-only MR.
- The compact date picker on Start Session stays at Apple's size (about 34 pt tall). Swap it for a larger control if the team wants no exceptions.
