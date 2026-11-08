# T-15 Design Plan: Core Calendar Interface

**Owns:** how T-15 will be built, and how it stays out of the way of T-14, T-16, and T-17.
**Does not own:** the task list (see [plan.md](../../plan.md)), required behavior (see [spec.md](../../spec.md)), or the app's lasting design (see [design.md](../../design.md); MRs A1 and D in [section 4.8](#48-files) copy the agreed parts there).

| | |
|---|---|
| Task | T-15, owner Vincent Zhou, milestone M2 (due Nov 6, 2026) |
| Status | Draft. Not yet agreed by the team. No code written. |
| Written against | `origin/main` at `d9b2ca0`. Line numbers refer to that commit. |
| Method | Elephant-Goldfish Model. See [Process record](#process-record). |

[Back to INDEX](../../INDEX.md)

---

## 1. Problem

[plan.md](../../plan.md) asks T-15 to "build the calendar screen skeleton as it will look in the final app, and align it with real-world calendars so years, months, and weekdays display correctly."

The sources disagree on what that screen is:

| # | Conflict | Evidence | How this plan handles it |
|---|----------|----------|--------------------------|
| 1 | No source shows a month calendar. The task's "years, months" implies one. | Wireframe 05 (`docs/Wireframes.pdf`, page 10) shows day chips above full-width time rows. Wireframe change log row T1 (page 19) removed a 7-column **time** grid because targets fell under 48 pt. `design.md:274-277` still specifies that 7-column grid. | Chip strip and time rows ship first. The month grid is a separate, cuttable step. Team decision D2. |
| 2 | M2 has no sessions, but availability is defined per session. | `plan.md:18` puts full sessions outside M2. `design.md:360` stores availability under `sessions/{id}`. Wireframe change log row N6 says free times apply per session. | The T-15 screen does not depend on sessions. Team decision D1. |
| 3 | T-15 and T-16 can both claim the day type, the time rows, and selection. | T-16 says "calendar day object" and "select and deselect days and times". T-15 says "UI for calendar". | Split in [section 5](#5-interference-with-teammates). Decision D3. |
| 4 | Time slots differ. | Code and wireframe: hourly, starting 9 AM through 8 PM (`AvailabilityView.swift:35`). `design.md:495-497`: 30-minute slots, 8 AM to 10 PM. | The ViewModel takes its list of times as a parameter, so T-15 does not block on this. Decision D4. |
| 5 | The existing code does not follow design.md. | `SessionStore` is a single `ObservableObject` read directly by views, with no services or ViewModels. `OverlapCore` is empty and not linked to the app. No test targets, `Localizable.xcstrings`, or `Assets.xcassets` exist. | New code follows design.md. T-15 does not rewrite old code. Decision D6. |

Existing weekday labels are already correct for the device's zone, so T-15 is not fixing wrong labels. Two real weaknesses remain, and T-15 designs around them without touching them:

- Day chips show no month or year, so a range crossing months reads "30, 31, 1, 2" (`AvailabilityView.swift:21`).
- `TimeSlot` stores a day as an absolute local midnight (`Models.swift:4-7`). Midnight Nov 1 in Chicago is Oct 31 in Los Angeles, so a day can shift when the device's zone changes, and `TimeSlot` values from different zones never match. **This matters most to T-17.**

## 2. Technical Plan

Add one new, session-independent **Calendar tab**. It shows a month and year header, a day picker, and wireframe 05's time rows for the selected day. All date logic goes in a new civil-date layer in `OverlapCore`, where it can be tested with `swift test` on macOS and Windows.

T-15 saves nothing and reads no account. T-16 plugs in through one small protocol, `DayMarksStore`, and T-17 reuses the views ([section 4.3](#43-contracts)).

**Delivery is five small merge requests.** Dates assume the 24-hour review norm (`docs/CONVENTIONS.md:23`). Nov 2 is a Monday.

| MR | Branch | Opened | Merged by | Contents | If it runs late |
|----|--------|--------|-----------|----------|-----------------|
| **P** | `feature/T-15-calendar-interface` | Nov 2 | Nov 3 | This plan, its INDEX line, the plan.md "started" update, and the AI entry. | Teammates can read the branch once it is pushed. |
| **A1** | `feature/T-15-core` | Nov 2 | Nov 3 | `OverlapCore` date types, `CalendarSlots`, `DayMarksStore`, tests, and the design.md sections describing them. No project file change. | Blocks T-16's use of the types. Do this first. |
| **A2** | `feature/T-15-core-link` | After A1 merges | Nov 3, with same-day review requested | `project.pbxproj` local package link, plus the required AI-assistance entry if an assistant helped, and nothing else. | Blocks T-15's screen from merging. See the project-file rules in [section 5.4](#54-merge-order). |
| **B** | `feature/T-15-calendar-screen` | Nov 4. If A2 has not merged, branched from A2's branch and targeting it until A2 merges, then retargeted to `main` | Nov 5 | Calendar tab: header, chip strip, time rows, ViewModel, in-memory store, string catalog. | **Minimum that completes T-15.** |
| **C** | `feature/T-15-month-grid` | By noon Nov 5, branched from B and targeting B's branch until B merges, then retargeted to `main` | Nov 6 | Month grid as the default on screens wide enough for it. | **Cut if not open by noon Nov 5, or if B has not merged by the end of Nov 5.** The chip strip stays. |

MR **D** (`docs/T-15-calendar-decisions`) is a small docs MR, opened Nov 4 with whatever is answered or defaulted by then, with later answers in a follow-up: AC-18, the design.md §6 rows, and the M2 row in plan.md. It does not block A1, A2, B, or C.

These branches all carry the task ID, though `docs/CONVENTIONS.md:28` says one branch per task. The split exists so the project-file change can merge on its own. Say so in MR P.

**Scope limits.** Not in T-15: saving marks, Firebase, session integration, group data, calendar import, a year picker, swipe paging, changes to `TimeSlot`, adding identifiers or catalog strings to existing screens, and converting times between viewers' time zones.

## 3. Alternatives

| Alternative | Why it lost |
|-------------|-------------|
| `DatePicker(.graphical)` | No per-day marks or counts, so T-17 could not reuse it. No per-day `accessibilityIdentifier` (`design.md:142`). |
| `UICalendarView` | Handles locale, first weekday, and leap years for free, and is the most credible alternative. It does not guarantee the 8 pt gaps in QR-03 or per-day identifiers, and it is harder for T-17 to reuse. Not prototyped, so this is a reasoned choice, not a measured one. Do not start it as a late fallback: if C slips, keep the chip strip. |
| Chip strip only, with a month and year header | Fully viable, and exactly what MR B ships. The month grid is added only because the task says "years, months" and a month view is what people expect from a calendar. Choose this if the team rejects the month grid (D2). |
| Build the calendar into `AvailabilityView` | It depends on `SessionStore`, `TimeSlot`, and a session, which M2 excludes, and T-16 and T-17 are likely to edit that file. |
| The 7-column weekly time grid in `design.md:274-277` | Already rejected by the team (change log T1). It also needs horizontal scrolling on every iPhone. |
| One merge request for everything | One failure, such as an Xcode project rewrite, would hold back the date types Kush needs. |

## 4. Detailed Implementation

### 4.1 Before writing code

1. **This plan is not on `main` until MR P merges.** Until then, branch A1 from `feature/T-15-calendar-interface` so the plan stays available, target that branch, and retarget `main` once P merges. After P merges, `git fetch origin` and branch from `origin/main`, not local `main`, except where the table in section 2 says an MR is stacked. Do not copy the plan onto an implementation branch.
2. Open MR P and post the decisions in [section 5.3](#53-decisions-needed).
3. **Only D3 gates A1**, and only because Kush may already have a day type. Ask Kush directly. If there is no reply by the end of Nov 2, open A1 anyway: its names are additive, and any rename is cheap until T-16 merges. Every other decision has a default in section 5.3.

### 4.2 Date rules (MR A1)

**A calendar day is a civil date (year, month, day), not an instant.**

| Concern | Rule |
|---------|------|
| Month math | Use a private Gregorian calendar fixed to GMT, so DST and missing midnights cannot affect it. |
| Converting to or from `Date` | Only in the two conversions in [section 4.3](#43-contracts), each taking an explicit `TimeZone`. |
| DST | Build times from wall-clock components, as `design.md:526` does. Never add 86,400 seconds. Time windows start at 4 AM or later (`design.md:524`), so no listed time is skipped. |
| First weekday | `OverlapCore` takes it as an `Int` parameter and never reads `Calendar.current`. The view passes `@Environment(\.calendar).firstWeekday`. |
| Time zone | M2 uses the device zone. See [section 4.5](#45-clock-and-time-zone-updates). |
| Calendar system | Always Gregorian, matching `GridSpec` (`design.md:509`). Locale controls language and digits only. Accepted for M2: a user on a Buddhist device calendar sees Gregorian here but their own calendar in other screens' date pickers and labels. |
| Formatting | In the app (`design.md:778`): `Date.FormatStyle` with explicit locale, Gregorian calendar, and the given zone, applied to noon of the day. Format day numbers rather than using `String(day)`. |
| Weekday header labels (MR C) | A Gregorian `Calendar` with the view's locale: `shortStandaloneWeekdaySymbols[w - 1]` for each `w` in `weekdayOrder`. VoiceOver uses `standaloneWeekdaySymbols`. |

**Edge cases:**

| Input | Behavior |
|-------|----------|
| Year outside 1900...2100 | `CalendarDate.init?` and `CalendarMonth.init?` return `nil`. This keeps `isoString` at four digits and avoids the Gregorian calendar's 1582 cutover. |
| `CalendarMonth.next` at December 2100, `previous` at January 1900 | Returns the same month. |
| `CalendarDate.init(_:in:)` with an instant outside those years | `precondition` failure. A device clock cannot reach it in normal use. |
| `CalendarSlots.applying(.unavailable, ...)` | Returns `marked` unchanged. |
| `adding(days:)` past either year limit | `precondition` failure, a programmer error as in `design.md:522`. The UI cannot reach it. |
| `firstWeekday` outside 1...7 | `precondition` failure. |
| `isoString` parsing | Strict: exactly `dddd-dd-dd` in ASCII digits, and a real date. `"2026-2-3"` returns `nil`. |
| `Codable` decoding an invalid string | Throws `DecodingError`. |
| `instant(minuteOfDay:in:)` outside `0..<1440`, or `Calendar` returning `nil` | Returns `nil`. Never force-unwrap. `CalendarSlots.isPast` treats `nil` as past, so the row is disabled rather than crashing. |

### 4.3 Contracts

Only these signatures are pinned. Internals are free.

**`OverlapCore`, owned by T-15:**

```swift
public struct CalendarDate: Hashable, Comparable, Codable, Sendable {
    public let year: Int, month: Int, day: Int
    public init?(year: Int, month: Int, day: Int)
    public init(_ instant: Date, in timeZone: TimeZone)
    public init?(isoString: String)
    public var isoString: String
    public func adding(days: Int) -> CalendarDate
    public func instant(minuteOfDay: Int, in timeZone: TimeZone) -> Date?
}
// Codable encodes a single "yyyy-MM-dd" string, the same format as GridSpec.startDate.

public struct CalendarMonth: Hashable, Comparable, Sendable {
    public let year: Int, month: Int
    public init?(year: Int, month: Int)
    public init(containing date: CalendarDate)
    public var next: CalendarMonth
    public var previous: CalendarMonth
    public var days: [CalendarDate]
    public func defaultSelection(today: CalendarDate) -> CalendarDate  // today if in this month, else day 1
}

public enum MonthGrid {
    /// Weeks of exactly 7 entries; nil marks a blank cell. firstWeekday: 1 = Sunday ... 7 = Saturday.
    public static func weeks(of month: CalendarMonth, firstWeekday: Int) -> [[CalendarDate?]]
    public static func weekdayOrder(firstWeekday: Int) -> [Int]
}

public enum CalendarSlots {
    public static let hourlyNineToNine: [Int]   // 540, 600, ... 1200: 12 starts, 9:00 AM through 8:00 PM
    /// True when the slot's start is before now (design.md:268), or when its instant is nil.
    public static func isPast(day: CalendarDate, minuteOfDay: Int, now: Date, in timeZone: TimeZone) -> Bool
    public static func openMinutes(day: CalendarDate, minutes: [Int], now: Date, in timeZone: TimeZone) -> [Int]

    public enum BulkAction: Equatable, Sendable { case selectAll, clear, unavailable }
    /// .unavailable when open is empty; .clear when every open minute is marked; otherwise .selectAll.
    public static func bulkAction(marked: Set<Int>, open: [Int]) -> BulkAction
    /// .selectAll adds the open minutes; .clear removes them; past marks are never changed.
    public static func applying(_ action: BulkAction, to marked: Set<Int>, open: [Int]) -> Set<Int>
}

// The seam for T-16. Implementations are @Observable, so the screen updates when marks change.
@MainActor public protocol DayMarksStore: AnyObject {
    func marks(on day: CalendarDate) -> Set<Int>                 // minutes of day
    func setMarks(_ minutes: Set<Int>, on day: CalendarDate)
    func markedDays(in month: CalendarMonth) -> [CalendarDate: Int]  // day to count, for badges
}
```

`DayMarksStore` ships in **MR A1, in `OverlapCore`**, so Kush can build against it right after A1, without waiting for the project-file link or MR B. T-16's Core data types and persistence logic need only A1. The `@Observable` type conforming to `DayMarksStore` needs the Observation module, which Core may not import (`design.md:49`), so it lives in the app target and needs A2. This differs from `design.md:47` and `design.md:660`, which put service protocols in the app target, and from `design.md:91`, which makes them `async` and `Sendable`. It is synchronous because marks are local until T-17. Record this in design.md §5.4 (see [section 4.8](#48-files)).

MR B ships `InMemoryDayMarksStore` in the app's `Services/Fake/`. T-16 supplies the persistent implementation, and may back it with `CalendarDay` values.

**App target. Views and their types.** The views are stateless, so T-17 can reuse them:

```swift
enum CalendarDayBadge { case none, marked(count: Int) }
enum SlotState { case free, notFree, past }
struct SlotRow: Identifiable { var minuteOfDay: Int; var state: SlotState; var id: Int { minuteOfDay } }

CalendarDayStrip(month:, selectedDay:, today:, timeZone:, badge: (CalendarDate) -> CalendarDayBadge, onSelectDay: (CalendarDate) -> Void)
CalendarMonthView(month:, selectedDay:, today:, firstWeekday:, timeZone:, badge: (CalendarDate) -> CalendarDayBadge, onSelectDay: (CalendarDate) -> Void)
DaySlotsView(day:, rows: [SlotRow], timeZone: TimeZone, onToggle: (Int) -> Void)   // the Int is minuteOfDay
```

T-17 adds its own `.group(free:total:)` cases and their rendering to `CalendarDayBadge` and `SlotState`. T-15 does not ship states it never produces.

**`CalendarViewModel`** (`@MainActor @Observable`, `design.md:91`):

```swift
init(store: any DayMarksStore, now: Date, timeZone: TimeZone, slotMinutes: [Int] = CalendarSlots.hourlyNineToNine)
private(set) var displayedMonth: CalendarMonth
private(set) var selectedDay: CalendarDate
private(set) var today: CalendarDate
var timeZone: TimeZone { get }
var rows: [SlotRow] { get }
var bulkAction: CalendarSlots.BulkAction { get }
func badge(for day: CalendarDate) -> CalendarDayBadge
func showPreviousMonth(); func showNextMonth(); func showToday()
func select(day: CalendarDate)
func toggle(minuteOfDay: Int)
func performBulkAction()
func updateClock(now: Date, timeZone: TimeZone)
```

The initializer computes `today`, `displayedMonth`, and `selectedDay` from its arguments and does nothing else (`design.md:77`).

The ViewModel defends itself against stale views. `toggle(minuteOfDay:)` does nothing for a past minute or one not in `slotMinutes`. `select(day:)` also moves `displayedMonth` to the month containing that day.

**Who builds it.** `RootView` adds `CalendarView()` with no arguments. `CalendarView.init(store: any DayMarksStore = InMemoryDayMarksStore())` builds the ViewModel in `@State` with `now: .now, timeZone: .current`. T-16 connects by passing its store on the tab line. A store built by the view departs from `AppServices` (`design.md:51`, `design.md:59`). This is temporary, because `AppServices` does not exist yet. Record it in design.md, and move the store there when `AppServices` arrives.

### 4.4 The screen (MR B, then MR C)

**Navigation.** Add one line after `OverlapApp.swift:32`: a fourth tab, `CalendarView`, labeled "Calendar", icon `calendar.badge.checkmark` (Sessions already uses `calendar`), `.tag(3)`. No new `Route`. Existing `tab = 2` jumps still work. The label uses a catalog key: `Label("calendar.tab", systemImage: "calendar.badge.checkmark")`, with the value "Calendar".

**If D2 rejects a tab:** add `Route.calendar`, a `case` in `navigationDestination`, and a Home button that pushes it, and add `HomeView.swift` to the MR. Hold the store in `RootView`, because each push rebuilds `CalendarView` and would otherwise lose marks. That destination line becomes T-16's connection point. Add a `navigationTitle`, since the tab label is gone.

**Container.** From MR B on, `CalendarView` uses its own `ScrollView`, not `Page`, and copies `Page`'s `.background(Palette.background)` and `.navigationBarTitleDisplayMode(.inline)`. Its content is capped at 600 pt wide and centered, as in `Page`. Side padding is 24 pt, except 3 pt around the grid in MR C.

**Layout, top to bottom:**

1. **Header.** There is no separate "Calendar" title; the tab label names the screen. "November 2026" in `.largeTitle.bold()`, marked as an accessibility header, with Previous, Next, and **Today** buttons, each at least 48 × 48 pt. Use `chevron.backward` and `chevron.forward` so they mirror in right-to-left languages. The header wraps with `ViewThatFits`, as `HomeView` does.
2. **Day picker.**
   - **MR B:** chip strip with every day of the displayed month, in the style of wireframe 05's chips and `AvailabilityView.swift:21-25`. Each chip shows weekday and day number. The strip scrolls horizontally to keep the selected chip visible, on selection and on month change.
   - **MR C:** month grid. A weekday header row, then 7 × 48 pt cells with 8 pt gaps. Days outside the month are blank, not grayed out, because gray `.secondary` text likely misses 4.5:1 (AC-16).
3. **Legend and notice.** Legend: Free (`checkmark.circle.fill`) and Not free (`circle`). Notice, in a `Card` with `.primary` text (not the existing `Note`, which uses `.secondary`): "Marks on this screen aren't saved yet." **The notice is required while the in-memory store is in use**, because rows that silently lose marks would go against QR-04. It is removed by whichever MR connects T-16's store.
4. **Selected day heading.** "Sunday, November 1, 2026", marked as an accessibility header.
5. **Time rows.** Wireframe 05's full-width rows, at least 56 pt tall with 8 pt gaps:

   | State | Text | Symbol | Tap | Border |
   |-------|------|--------|-----|--------|
   | `.free` | "Free" | `checkmark.circle.fill` | Toggle | 2 pt `Palette.ink` |
   | `.notFree` | "Not free" | `circle` | Toggle | 1 pt `Palette.border` |
   | `.past` | "Past" | `clock` | Disabled | 1 pt `Palette.border` |

6. **Bulk button**, from `viewModel.bulkAction`:

   | Action | Label | Enabled |
   |--------|-------|---------|
   | `.selectAll` | "Select all of Sun" | Yes |
   | `.clear` | "Clear Sun" | Yes |
   | `.unavailable` | "Select all of Sun" | No |

**Choosing the layout in MR C.** Use the chip strip when `dynamicTypeSize.isAccessibilitySize` is true. Otherwise wrap a fixed 384 pt grid and the strip in `ViewThatFits(in: .horizontal)`. The math: 7 × 48 + 6 × 8 = 384 pt, and 3 pt insets need a 390 pt width. So 390 pt or wider gets the grid, and 375 pt phones or Display Zoom get the strip. If `ViewThatFits` picks wrongly, read the width with `onGeometryChange` and use the grid at 390 pt or wider. On iPad and in landscape, the grid is centered within the 600 pt content width.

**Interaction rules:**

- Tapping a day **focuses** it. It never marks availability. Only time rows and the bulk button mark.
- Changing months applies `defaultSelection(today:)`.
- **Today** sets the displayed month and selected day to today.
- Selecting a day does not scroll the page vertically. Check during manual testing that time rows are still discoverable below a 6-row grid.
- A past day can be viewed, with every row `.past`. A row is past once its start time has passed, so the current hour's row is disabled too (`design.md:268`).
- A past row shows "Past" even if it holds a mark.
- With no data: no badges, every future row reads "Not free", and the notice shows. T-15 has no loading or offline states, because it makes no network calls.

### 4.5 Clock and time zone updates

`CalendarView` reads `@Environment(\.timeZone)` and calls `viewModel.updateClock(now: .now, timeZone:)`:

- when the view appears;
- every 60 seconds, from a loop in `.task`, so rows turn past while the screen is open;
- on `UIApplication.significantTimeChangeNotification`;
- when `scenePhase` becomes `.active`, and when the environment's zone changes.

`updateClock` stores the new values and recomputes `today`. If the selected day was the old today, the selection moves to the new today, and the displayed month follows it. Otherwise the selection and month stay where they are. Marks are keyed by civil date, so they do not move when the zone changes.

### 4.6 Accessibility

| Requirement | Implementation |
|-------------|----------------|
| QR-01 | Selected day: bold text, 2 pt `Palette.ink` border, and `Palette.surface` fill, per wireframe 05. Today: thick underline. Marked: a small dot, plus a VoiceOver count. Rows use a symbol and words. Colors come from `Palette`, with no new asset colors. |
| QR-02 | Day label: "Sunday, November 1, 2026, today, selected, 2 times marked", with the `.isSelected` trait when selected. Row label: "Sunday, November 1, 9:00 AM, not free", with the hint "Double-tap to toggle" on rows that can be toggled. Previous and Next name their target month. Announce month changes. Hide blank cells from VoiceOver. |
| QR-03 | 48 × 48 pt targets with 8 pt gaps in both layouts. |
| AC-16 | The strip takes over at accessibility text sizes. Use `.primary` text. Nothing truncates. |
| Identifiers | `calendar.prev`, `calendar.next`, `calendar.today`, `calendar.day.2026-11-01`, `calendar.slot.540`, `calendar.selectAll`. |
| Strings | `code/Overlap/Resources/Localizable.xcstrings`, with `calendar.*` keys only (`docs/CONVENTIONS.md:46`). See [section 5.2](#52-shared-files). |

### 4.7 Tests

The app has no test target, so all pure logic goes in `OverlapCore` (`design.md:48`). Use Swift Testing in `code/OverlapCore/Tests/OverlapCoreTests/`. Write these before the implementation.

| Case | Expected |
|------|----------|
| Nov 2026, first weekday Sunday (1) | 0 leading blanks, 5 rows, 30 days; Nov 1 is a Sunday |
| Nov 2026, Monday (2) | 6 leading blanks, 6 rows |
| Nov 2026, Saturday (7) | 1 leading blank, 5 rows |
| Feb 2026 Sunday-first; Feb 2027 Monday-first | Exactly 4 rows each |
| Aug 2026, Sunday-first | 6 leading blanks, 6 rows, 31 days |
| February 2028, 2000, 1900, 2100 | 29, 29, 28, 28 days; Feb 1, 2028 is a Tuesday |
| `weekdayOrder` for 1, 2, 7 | `[1,2,3,4,5,6,7]`, `[2,3,4,5,6,7,1]`, `[7,1,2,3,4,5,6]` |
| Every grid, 2020 through 2030, each first weekday | Each row has 7 entries; days ascend with no gaps or duplicates; blanks only at the ends |
| Dec 2026 `next`; Jan 2027 `previous` | Year rolls over |
| Dec 2100 `next`; Jan 1900 `previous` | Same month |
| `CalendarDate` validation | Rejects 2026-02-30, 2026-13-01, 2027-02-29, year 1899, year 2101; accepts 2028-02-29 |
| `isoString` and `Codable` | Round trip through `"yyyy-MM-dd"`, with zero padding; rejects `"2026-2-3"`; decoding `"2026-02-30"` throws |
| `adding(days:)` | Crosses month and year ends and Feb 29 |
| Chicago, 05:30Z on Nov 1 and on Nov 2, 2026 | Both are civil Nov 1 (the 25-hour day) |
| Chicago, 06:30Z on Mar 8 and on Mar 9, 2026 | Mar 8 and Mar 9 |
| 2026-11-01T03:00Z | Oct 31 in Chicago; Nov 1 in Tokyo |
| Havana, 2026-03-08T05:00Z (local midnight does not exist) | Civil Mar 8; no crash |
| `instant(minuteOfDay: 540)` in Chicago on Nov 1, 2026 and Mar 8, 2026 | 15:00Z and 14:00Z (9:00 AM wall clock) |
| `instant(minuteOfDay:)` with -1 and 1440 | `nil` |
| `defaultSelection(today:)` | Today when in the month; day 1 otherwise |
| `hourlyNineToNine` | 12 values, from 540 to 1200 |
| `isPast` | Start before now is true; start equal to now is false; a `nil` instant is true |
| `openMinutes` | A past day returns none; today returns only later starts; a future day returns all |
| `bulkAction` | Empty open is `.unavailable`; all open marked is `.clear`; otherwise `.selectAll`; a marked past minute does not count |
| `applying` | `.selectAll` adds open minutes; `.clear` removes them; past marks are kept in both; `.unavailable` changes nothing |

**Manual checks**, recorded in [docs/TESTING.md](../TESTING.md):

- **Marking (B):** a row toggles; Select all then Clear work; tapping a day does not mark it; marks survive moving between days and months; past rows and past days are disabled; the notice shows.
- **Text and modes (B, C):** the largest accessibility text size, grayscale filter, VoiceOver walk-through, dark mode, 24-hour time, and Accessibility Inspector contrast.
- **Clock (B):** change the device's time zone with the app open, and leave it open across midnight. Selected today follows to the new today; a different selected day stays.
- **Dates (B):** tap forward to February 2028 and confirm Feb 29 appears, labeled Tuesday. Cross December to January.
- **Region (C only):** United States (Sunday first), United Kingdom (Monday first), Egypt (Saturday first). The strip has no weeks, so this has nothing to check without the grid.
- **Width (C only):** a 393 pt or 402 pt simulator shows the grid. A fixed 375 pt SwiftUI preview or Display Zoom shows the strip. No 375 pt simulator is installed on Vincent's Mac. Confirm time rows are discoverable below a 6-row month.

Before each MR, run the [README checks](../../README.md#checks) that exist: Build, `OverlapCore` tests, and Format. The app unit-test check cannot pass yet because there is no test target. State that in the MR rather than implying it passed.

**Format passes** when the files the MR adds or changes are clean under `swift format lint` with the default configuration (`docs/CONVENTIONS.md:42`). Existing files use other formatting and may report warnings. Do not reformat them; note any existing warnings in the MR.

### 4.8 Files

**Add** (one type per file, `docs/CONVENTIONS.md:44`):

| MR | Under `code/` |
|----|---------------|
| A1 | `OverlapCore/Sources/OverlapCore/Models/CalendarDate.swift`, `.../Models/CalendarMonth.swift`, `.../Logic/MonthGrid.swift`, `.../Logic/CalendarSlots.swift`, `.../Logic/DayMarksStore.swift`, `OverlapCore/Tests/OverlapCoreTests/CalendarDateTests.swift`, `.../CalendarMonthTests.swift`, `.../MonthGridTests.swift`, `.../CalendarSlotsTests.swift` |
| B | `Overlap/ViewModels/CalendarViewModel.swift`, `Overlap/Services/Fake/InMemoryDayMarksStore.swift`, `Overlap/Views/Calendar/CalendarView.swift`, `.../CalendarDayStrip.swift`, `.../CalendarDayCell.swift`, `.../DaySlotsView.swift`, `.../CalendarDayBadge.swift`, `.../SlotState.swift`, `.../SlotRow.swift`, `Overlap/Resources/Localizable.xcstrings` |
| C | `Overlap/Views/Calendar/CalendarMonthView.swift` |

**Change:**

| File | MR | Change |
|------|----|--------|
| `INDEX.md` | P | List this plan |
| `plan.md` | P, D, last | P: set T-15's Issue / Branch cell to `feature/T-15-calendar-interface`. D: add AC-18 to the M2 row. Last: Done row with AI assistance, on `docs/T-15-done`, after the last of B and C merges or C is cut |
| `design.md` | A1 | New `OverlapCore` subsection for the Core types in section 4.3; a §5.4 note recording `DayMarksStore`, why it is synchronous and lives in Core, and that the view-built store is temporary |
| `design.md` | B | Calendar row in §2's screen table; new §2.5 Calendar after line 311; `CalendarViewModel` row in §3; new files in §5.1. Marked **(proposed)** until D2 is answered |
| `design.md` | D | Agreed decisions in §6. Remove B's (proposed) marks if B has merged; if B has not merged and D2 is answered, B ships without them |
| `spec.md` | D | AC-18, if agreed (`docs/CONVENTIONS.md:15`) |
| `code/Overlap.xcodeproj/project.pbxproj` | A2 | Local package link only |
| `code/Overlap/OverlapApp.swift` | B | One tab line |
| `code/Overlap/Views/Calendar/CalendarView.swift` | C | Replace the strip with the layout choice in section 4.4 |
| `docs/TESTING.md` | B, C | Manual results |
| `docs/ai-assistance/` | Each | Entry before each push (`AGENTS.md`). Also cite AI-assisted code in each new source file, in the CS407 policy's format (`plan.md:57`, `docs/CONVENTIONS.md:52`). **The format is not in this repository: get it from the policy before writing code** |

**Do not change:** `Models.swift`, `SessionStore.swift`, `AvailabilityView.swift`, `Components.swift`, `Package.swift`.

**Proposed AC-18:** "The calendar shows the correct month, year, and weekday for any date from 1900 through 2100, including leap years. Today is identified by more than color. Where a month grid is shown, its weeks start on the first weekday of the device's region." Target M2.

**Linking the package (A2).** Requires A1 merged, because an empty package does not build. In Xcode, use **File → Add Package Dependencies → Add Local** with `code/OverlapCore`, as `design.md:693` says. Then:

1. Decline any "recommended settings" prompt.
2. Read the diff. `objectVersion` must still be 71, and `EXCLUDED_SOURCE_FILE_NAMES` must remain in both configurations (lines 123 and 139). Only package entries should be added.
3. **If anything else changed:** `git restore code/Overlap.xcodeproj/project.pbxproj` and try once more. If Xcode changes it again, make the link in Xcode, copy only the package entries into a clean copy of the file by hand, and say so in the MR.
4. **Prove the link.** Temporarily add `import OverlapCore` and a use of `CalendarMonth` to `OverlapApp.swift`, and build. Then discard that edit. A build with nothing importing the package proves nothing.
5. From `code/`, build both configurations:

   ```
   xcodebuild -project Overlap.xcodeproj -scheme Overlap -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
   xcodebuild -project Overlap.xcodeproj -scheme Overlap -configuration Release -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
   ```

**T-15 is done when:** MRs A1, A2, and B are merged; the tests and manual checks above pass and are recorded; and plan.md records the AI assistance. If D7 is yes, AC-18 is in spec.md and the T-15 MRs cite it; its first-weekday clause then applies only if MR C ships. If D7 is no, or unanswered, the MRs cite "UI for calendar" from plan.md and say no AC applies.

## 5. Interference With Teammates

**No teammate has a code branch for T-14, T-16, or T-17 on the remote as of Nov 1.** So the T-16 and T-17 items below are forecasts from the task text, not observed conflicts. Ask about local work first.

### 5.1 By task

| Teammate and task | What can collide | Risk | How to avoid it |
|-------------------|------------------|------|-----------------|
| **Zachary, T-14** | `project.pbxproj`: adding Firebase packages and linking `OverlapCore` edit the same sections (lines 21-22, 63-64, and a new `packageReferences` key). | **High.** A bad merge breaks `main`. | Keep one project-file MR open at a time ([section 5.4](#54-merge-order)). On conflict, take `main` and re-add the package in Xcode; do not hand-merge conflict markers. |
| Zachary, T-14 | `FirebaseApp.configure()` crashes on launch without the untracked `GoogleService-Info.plist`, which would stop T-15's and everyone's demo runs. | **Medium to high** | Zachary shares the file the day T-14 merges, or guards startup until then. |
| Zachary, T-14 | Firebase imported into `OverlapCore` would break the Windows build (`design.md:859`). | Low likelihood, high impact | Firebase stays in the app target. T-15's Core types have no Firebase dependency. |
| Zachary, T-14 | `OverlapApp.swift` lines 5-9 and 25 vs. T-15's tab line. | Low: separate hunks | Nobody moves `Route` out of this file during M2. |
| **Kush, T-16** | Both might define a day type. `plan.md:28` says "the full calendar is composed of these day objects", but T-15's views take `CalendarDate` and closures. | **High likelihood, medium impact** | Vincent owns `CalendarDate` and `CalendarMonth`. Kush owns `CalendarDay`, which **contains** a `CalendarDate`, plus the store behind `DayMarksStore`. The calendar is composed of day objects in T-16's store, and the views get plain values from it. Agree in D3. |
| Kush, T-16 | Both might build rows and selection state. | **High likelihood, medium impact** | T-15 owns rendering (`DaySlotsView`) and day focus. T-16 owns marks and saving. |
| Kush, T-16 | "Select days" could mean focus a day or mark a whole day. | Medium | Tap focuses. The bulk button marks. Agree in D3. |
| Kush, T-16 | AC-09 requires **Confirm**, but nothing assigns it on this screen. | Medium | **Default: save on each toggle**, which `setMarks` already supports. If T-16 chooses Confirm instead, T-16 adds a `commit` method to `DayMarksStore` and a button below the bulk button in `CalendarView`, and `setMarks` becomes a draft write. T-15 adds no Confirm. Settle in D3, and check the choice against AC-09. |
| Kush, T-16 | Connecting T-16's store depends on merge order. | Low if planned | Whichever of B and T-16 merges second makes the connection: pass the store on the tab line and remove the notice. T-16's data types can merge any time after A1. |
| Kush, T-16 | If T-16 changes `TimeSlot` or `SessionStore.saveTimes` (`SessionStore.swift:62-66`), T-15 is unaffected only if it stays out. | None for T-15 | T-15 does not use them. |
| **Arsalan, T-17** | Building a second calendar UI for the shared view. | **Medium** | T-17 reuses `CalendarMonthView`, `CalendarDayStrip`, and `DaySlotsView`, and adds `.group` states. If it needs them before MR C, it builds on the strip. |
| Arsalan, T-17 | Adding its own entry point at `OverlapApp.swift:32`, next to T-15's line. | Certain but trivial | Resolve on rebase. Wireframe 11 suggests Friends as its home. |
| Arsalan, T-17 | `TimeSlot` values never match across accounts in different zones (`Models.swift:4-6`). Switching to a civil-date key has the opposite failure: 9 AM Chicago and 9 AM Los Angeles compare equal, though they are different moments. | Low for a same-zone demo; **high** later | Use `CalendarDate` plus minute of day for M2. Assume one zone for the demo and say so in it. Store `timeZoneID` with the data, so M3 can compare across zones. |
| **Zachary, Kush, and Arsalan: T-14, T-16, T-17** | **Three tasks own "the availability model".** T-14 prepares it, T-16 defines it, and T-17 saves it. `design.md:360` has no path that works without a session, and `firestore.rules` is deny-all. T-15 is unaffected but supplies the date key. | **High** | Decision D1. Not T-15's to solve, but it is the team's biggest M2 risk, so raise it now. |
| Zachary and Arsalan | `SessionStore.userID` is the email (`SessionStore.swift:11`). T-14 may switch it to the Firebase uid, which would orphan local data keyed by email. | Medium, not T-15 | T-16 and T-17 key data by user, and T-14 announces the switch. |

### 5.2 Shared files

| File | Risk | Rule |
|------|------|------|
| `project.pbxproj` | **Highest.** Commit `d7860bb` shows an Xcode save rewriting the format, and the T-18 repair was needed afterward. `LastUpgradeCheck = 2630` suggests an older Xcode than Vincent's 27.1, so saving may churn the file. | Project-file changes get their own MR with only that file, plus the required AI-assistance entry if an assistant helped. One open at a time, tracked by Kush as Coordinator. Commit it only when you meant to change it. |
| `Localizable.xcstrings` | **Easy to miss.** `SWIFT_EMIT_LOC_STRINGS = YES` (lines 166, 187). Once a catalog exists, Xcode may add every hard-coded string in the app to it on build, dirtying each teammate's working tree. Not tested. | MR B commits `calendar.*` keys only, and discards anything else Xcode adds. If teammates' trees get noisy anyway, raise it in Discord rather than committing other screens' strings, which are out of scope. Prefix keys by area. |
| `OverlapCore/Models`, `Logic` | Low: separate files. | Names claimed: `CalendarDate`, `CalendarMonth`, `MonthGrid`, `CalendarSlots`, `DayMarksStore` (Vincent); `CalendarDay` (Kush). `GridSpec` in design.md is unclaimed. |
| `DayMarksStore.swift` | Low, but T-16 depends on it. | T-15 owns the file. Changes during M2 are agreed with Kush. |
| `Package.swift` | None. | Nobody needs to change it. |
| `SessionStore.swift`, `Models.swift`, `AvailabilityView.swift` | T-14, T-16, and T-17 among themselves. | T-15 stays out. |
| `design.md` | Medium: adjacent insertions conflict. | Each owner adds their own subsection. Do not edit inside §5.2's existing code block. |
| `plan.md` | Certain but trivial: rows 26-29 are adjacent. | Small plan-only edits, pushed promptly. Stale branches `docs/plan-m1-status` and `zrfitzpatric-main-patch-75539` also edit this file and should not be merged as they stand. |

### 5.3 Decisions needed

Post these in the team Discord on Nov 2. Replies are due within 24 hours on weekdays (`docs/CONVENTIONS.md:23`). **If there is no answer by the end of Nov 3, the default applies**, and T-15 says so in the MR.

| ID | Decide | Who | Recommendation | Default if unanswered | Effect on T-15 |
|----|--------|-----|----------------|-----------------------|----------------|
| D1 | Is M2 availability per account or per session? | Zachary (Product Owner), Kush, Arsalan | Per account for M2, keyed by `CalendarDate`, following `plan.md:18`. Accept a migration in M3. | None. T-14, T-16, and T-17 must settle it. | None on the UI. Does not gate T-15. |
| D2 | Are a month grid and a fourth tab acceptable, given neither appears in the wireframes? | Zachary | Yes to both, as long as the strip is the fallback. | Build both, marked (proposed). | If no to the grid, skip MR C. If no to the tab, use the Home button path in section 4.4. |
| D3 | The split in section 5.1: day type, store, rows, "tap focuses, bulk button marks", and who adds Confirm. | Vincent, Kush | As written. | As written; rename later if Kush objects. | **Gates A1 until the end of Nov 2 only.** |
| D4 | M2 time slots. | Kush, Arsalan | Hourly, 9 AM through 8 PM starts, matching the code and wireframe. Record in design.md. | Hourly. | None. The list is a parameter. |
| D5 | Project-file order and one-MR rule. | Kush (Coordinator) | [Section 5.4](#54-merge-order). | Section 5.4. | Sets when A2 merges. |
| D6 | Does M2's "design.md complete" mean rewriting it to describe the real code? | Team | Yes. Otherwise new code follows design.md and old code contradicts it. Not T-15's work alone. | T-15 adds only its own sections. | None. |
| D7 | Add AC-18. | Zachary | Yes. | Not added; see the done condition in section 4.8. | T-15 otherwise has no AC to cite (`docs/CONVENTIONS.md:30-32`). |
| D8 | Who is on Windows? `design.md:850` says two teammates are. | Team | Ask now. | None. | If Zachary cannot run Xcode, T-14's package step needs a Mac partner, and section 5.4 may change. |

**Vincent can decide alone:** layout details, view file names, Core internals behind the contract, identifiers and string keys, the test list, forcing Gregorian, and the in-memory store.

### 5.4 Merge order

This is a partial order. Items not linked here don't wait on each other.

- **T-15:** A1 → A2 → B → C.
- **T-14 Firebase packages:** after A2, under the project-file rules below. B uses no Firebase and can merge before or after T-14.
- **T-16:** Core data types and logic after A1, which includes `DayMarksStore`. The conforming store is in the app target and needs A2. Connecting to the screen comes after B, or B connects it if T-16 lands first.
- **T-17:** after T-14 and T-16's store. View reuse requires B.

**Project-file rules.** The 24-hour review norm makes A1 then A2 tight, so T-15 asks Kush for same-day review of both.

1. A2 has the first slot. If A2 is open at the end of Nov 3, it keeps the slot and merges next.
2. If A2 is not open by the end of Nov 3, T-14 may take the slot, and A2 is redone on top in Xcode.
3. If T-14 takes the slot, it holds it until the end of Nov 4. After that, A2 goes next and T-14 rebases.
4. B may stay open, stacked on A2's branch, the whole time. It cannot merge before A2. If A2 is redone, rebase B onto it.

## 6. Risks in This Plan

| Risk | Plan |
|------|------|
| The month grid is the weakest bet. No wireframe shows it, it barely fits with 3 pt margins, and small phones never see it. | It ships last, as a separate MR, and can be cut with no loss to T-15. D2 asks the team first. |
| A tall 6-row grid (about 330 pt) pushes time rows down the screen. | Manual check in MR C. If rows are not discoverable, that is a reason to cut C. |
| The schedule leaves no slack: B merges Nov 5, and M2 is due Nov 6. | A1 and A2 open early. C is the release valve. Anything still in review on Nov 5 gets a direct request to Kush as Coordinator. |
| The Calendar tab's data may not carry into M3, because wireframes treat free times as per session. | The views and `CalendarDate` carry over. Any M2 per-account data may not. That is the cost of `plan.md:18`, and why D1 is a team decision. |
| The demo shows unsaved marks if T-16 slips. | The on-screen notice stays until T-16 connects. |
| The fourth tab conflicts with wireframes 11 and 12 and may become clutter in M3. | It costs one line to move or remove. |
| Foundation may behave differently on Windows (`design.md:860`). | Tests pass the first weekday explicitly. A Windows teammate runs `swift test` once before M2 closes. |

## 7. Verified and Not Verified

**Verified on Nov 1, 2026, on Vincent's Mac (Xcode 27.1, Swift 6.4):**

- `main` at `d9b2ca0` builds for the iOS Simulator with signing off, in a scratch copy. It gives one non-fatal warning about `Info.plist` in Copy Bundle Resources.
- `swift build` in `code/OverlapCore` currently fails with "target 'OverlapCore' referenced in product 'OverlapCore' is empty". In a scratch copy with one source file and one Swift Testing test added, and the `.gitkeep` files left in place, `swift test` passes. So MR A1 removes the cause, and needs no `Package.swift` change.
- The weekday, leap-year, DST, Havana, and `instant` anchors in section 4.7 were run through Foundation in a throwaway script and match, including first weekdays for `en_US` (1), `en_GB` (2), and `ar_EG` (7). This tested Foundation's behavior, not code from this plan.
- `Assets.xcassets` and `Localizable.xcstrings` are absent from `main`. So the app icon from T-05 is not in the app, despite `design.md:311`. This is outside T-15; flag it to Zachary.
- Wireframe pages 10 and 19 say what this plan cites them for.

**Not verified:**

- Anything in this plan compiling or laying out as described. No plan code was built. This includes the `@Observable` `DayMarksStore` default argument in `CalendarView.init` under Swift 6.
- What Xcode 27.1 does to `project.pbxproj` on open or save.
- Whether a new string catalog auto-extracts strings on this project.
- Contrast figures, including the claim about `.secondary` text. Check with Accessibility Inspector.
- `swift test` on Windows.
- What teammates have locally or intend. Decisions D1 to D8 are unanswered.

## Process Record

| EGM phase | What happened |
|-----------|---------------|
| Elephant | A fresh subagent read the plan, design, spec, code, and wireframes, then proposed a design and critiqued it. Its critique moved the month grid to last and split the MRs. |
| Spec | Written from that report. Key claims were rechecked first (section 7). |
| Goldfish 1 | A second fresh subagent, given only this spec and the standing docs, returned **not ready**: 0 blockers, 10 major, 16 minor findings, mostly in MR B's contract, and stale citations. All were addressed in this revision. |
| Goldfish 2 | A third fresh subagent returned **ready with minor fixes**: 0 blockers, 3 major, 8 minor findings, on when T-16 could start, project-file fallback, and MR C's start date. All were addressed. |
| Goldfish 3 | A fourth fresh subagent returned **ready with minor fixes**: 0 blockers, 3 major, 7 minor findings, on the plan's absence from new branches, where T-16's store can live, and the citation format. All were addressed in this revision, except that the citation format is still needed from the CS407 policy. This final text was not retested. |
