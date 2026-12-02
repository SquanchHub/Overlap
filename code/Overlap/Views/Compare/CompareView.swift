import OverlapCore
import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// Shows when the people you pick are free at the same time (T-17, M2 demo).
/// See design.md §2.6.
struct CompareView: View {
  @State private var viewModel: CompareViewModel
  @Environment(\.locale) private var locale
  @Environment(\.timeZone) private var timeZone
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.calendar) private var calendar
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  init(directory: any AvailabilityDirectory, currentUserID: String) {
    _viewModel = State(
      initialValue: CompareViewModel(
        directory: directory, currentUserID: currentUserID, now: .now, timeZone: .current))
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        VStack(alignment: .leading, spacing: 8) {
          Text("compare.title").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
          Text("compare.subtitle").font(.subheadline).foregroundStyle(Palette.secondaryInk)
        }
        .fixedSize(horizontal: false, vertical: true)
        peopleSection
        if viewModel.loadState == .loaded, !viewModel.people.isEmpty {
          legend
          monthHeader
          dayPicker
          Text(dayHeading).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
          if viewModel.selectedIDs.isEmpty {
            Note(text: String(localized: "compare.pickSomeone"))
          }
          OverlapSlotsView(
            day: viewModel.selectedDay, rows: viewModel.rows, timeZone: viewModel.timeZone)
        }
      }
      .padding(24).frame(maxWidth: 600).frame(maxWidth: .infinity)
    }
    .background(Palette.background)
    .navigationBarTitleDisplayMode(.inline)
    .task(id: viewModel.attempt) { await viewModel.start() }
    .onAppear(perform: updateClock)
    .onChange(of: scenePhase) { _, phase in if phase == .active { updateClock() } }
    .onChange(of: timeZone) { updateClock() }
  }

  // MARK: People

  @ViewBuilder private var peopleSection: some View {
    SectionTitle(text: String(localized: "compare.people"))
    switch viewModel.loadState {
    case .loading:
      HStack(spacing: 12) {
        ProgressView()
        Text("compare.loading")
      }
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier("compare.loading")
    case .failed:
      Card {
        Note(text: String(localized: "compare.error"), symbol: "exclamationmark.circle")
        Button("compare.retry", action: viewModel.retryTapped)
          .buttonStyle(ActionStyle(primary: false))
          .accessibilityIdentifier("compare.retry")
      }
    case .loaded where viewModel.people.isEmpty:
      Note(text: String(localized: "compare.empty"))
    case .loaded:
      ComparePeopleList(viewModel: viewModel)
      ForEach(viewModel.unmarkedSelection) { person in
        Note(text: viewModel.noMarksNote(for: person))
      }
    }
  }

  // MARK: Calendar

  private var legend: some View {
    AdaptiveStack(spacing: 16) { legendItems }.font(.caption)
  }

  @ViewBuilder private var legendItems: some View {
    Label("compare.level.full", systemImage: OverlapLevel.full.symbol)
    Label("compare.level.partial", systemImage: OverlapLevel.partial.symbol)
    Label("compare.level.none", systemImage: OverlapLevel.none.symbol)
  }

  @ViewBuilder private var monthHeader: some View {
    if dynamicTypeSize >= .xxLarge {
      VStack(alignment: .leading, spacing: 12) {
        monthTitleText
        HStack(spacing: 8) { monthButtons }
      }
    } else {
      HStack(spacing: 8) {
        monthTitleText
        Spacer()
        monthButtons
      }
    }
  }

  private var monthTitleText: some View {
    Text(monthTitle(viewModel.displayedMonth)).font(.title2.bold())
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityAddTraits(.isHeader)
  }

  @ViewBuilder private var monthButtons: some View {
    let month = viewModel.displayedMonth
    Button(action: viewModel.showPreviousMonth) {
      Image(systemName: "chevron.backward").frame(width: 48, height: 48)
        .contentShape(Rectangle())
    }
    .disabled(month.previous == month)
    .accessibilityLabel(Text("calendar.prev \(monthTitle(month.previous))"))
    .accessibilityIdentifier("compare.prev")
    Button(action: viewModel.showNextMonth) {
      Image(systemName: "chevron.forward").frame(width: 48, height: 48)
        .contentShape(Rectangle())
    }
    .disabled(month.next == month)
    .accessibilityLabel(Text("calendar.next \(monthTitle(month.next))"))
    .accessibilityIdentifier("compare.next")
    Button(action: viewModel.showToday) {
      Text("calendar.today").font(.body.weight(.semibold)).padding(.horizontal, 14)
        .frame(minWidth: 48, minHeight: 48)
        .overlay(Capsule().strokeBorder(Palette.border, lineWidth: 1.5))
        .contentShape(Capsule())
    }
    .accessibilityIdentifier("compare.today")
  }

  /// Same rule as the Calendar tab: the month grid when it fits, otherwise the day strip.
  @ViewBuilder private var dayPicker: some View {
    if dynamicTypeSize.isAccessibilitySize {
      strip
    } else {
      ViewThatFits(in: .horizontal) {
        CalendarMonthView(
          month: viewModel.displayedMonth, selectedDay: viewModel.selectedDay,
          today: viewModel.today, firstWeekday: calendar.firstWeekday,
          timeZone: viewModel.timeZone, badge: viewModel.badge(for:),
          onSelectDay: viewModel.select(day:)
        )
        .fixedSize()
        .padding(.horizontal, 3)
        .frame(maxWidth: .infinity)
        strip.padding(.horizontal, 24)
      }
      .padding(.horizontal, -24)
    }
  }

  private var strip: some View {
    CalendarDayStrip(
      month: viewModel.displayedMonth, selectedDay: viewModel.selectedDay, today: viewModel.today,
      timeZone: viewModel.timeZone, badge: viewModel.badge(for:),
      onSelectDay: viewModel.select(day:))
  }

  private var dayHeading: String {
    viewModel.selectedDay.formatted(
      { $0.weekday(.wide).month(.wide).day().year() }, locale: locale, timeZone: viewModel.timeZone)
  }

  private func monthTitle(_ month: CalendarMonth) -> String {
    month.defaultSelection(today: viewModel.today).formatted(
      { $0.month(.wide).year() }, locale: locale, timeZone: viewModel.timeZone)
  }

  private func updateClock() {
    viewModel.updateClock(now: .now, timeZone: timeZone)
  }
}

extension OverlapLevel {
  /// The symbol shown with each level, so the level never depends on color alone.
  var symbol: String {
    switch self {
    case .full: "checkmark.circle.fill"
    case .partial: "circle.lefthalf.filled"
    case .none: "circle"
    }
  }
}
