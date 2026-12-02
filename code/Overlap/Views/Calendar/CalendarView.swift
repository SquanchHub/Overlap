import OverlapCore
import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.
// AI assistance: docs/ai-assistance/2026-12-02-kush-arora-t34-calendar-busy-drafts.md.
/// The Calendar tab keeps private busy blocks and existing free marks.
struct CalendarView: View {
  @State private var viewModel: CalendarViewModel
  @Environment(\.locale) private var locale
  @Environment(\.timeZone) private var timeZone
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.calendar) private var calendar
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  init(freeStore: any DayMarksStore, busyStore: any DayMarksStore) {
    _viewModel = State(
      initialValue: CalendarViewModel(
        store: freeStore, now: .now, timeZone: .current, busyStore: busyStore))
  }

  var body: some View {
    @Bindable var viewModel = viewModel
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Text("calendar.tab").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
        Picker("calendar.mode", selection: $viewModel.isBusyMode) {
          Text("calendar.mode.busy").tag(true)
          Text("calendar.mode.free").tag(false)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("calendar.mode")
        Text(viewModel.isBusyMode ? "calendar.busy.help" : "calendar.free.help")
          .font(.subheadline).foregroundStyle(Palette.secondaryInk)
        header
        dayPicker
        VStack(alignment: .leading, spacing: 8) {
          Text(dayHeading).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
          syncNote
        }
        bulkButton
        DaySlotsView(
          day: viewModel.selectedDay, rows: viewModel.rows, timeZone: viewModel.timeZone,
          isBusyMode: viewModel.isBusyMode, onToggle: viewModel.toggle(minuteOfDay:))
      }
      .padding(24).frame(maxWidth: 600).frame(maxWidth: .infinity)
    }
    .background(Palette.background)
    .navigationBarTitleDisplayMode(.inline)
    .onAppear(perform: updateClock)
    .task {
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(60))
        updateClock()
      }
    }
    .onReceive(
      NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
    ) { _ in
      updateClock()
    }
    .onChange(of: scenePhase) { _, phase in if phase == .active { updateClock() } }
    .onChange(of: timeZone) { updateClock() }
    .onChange(of: viewModel.displayedMonth) {
      AccessibilityNotification.Announcement(monthTitle(viewModel.displayedMonth)).post()
    }
  }

  /// The title gets its own line at every text size: next to the buttons, a long month such as
  /// "November 2026" broke mid-word even at the default size (T-29).
  private var header: some View {
    VStack(alignment: .leading, spacing: 12) {
      title
      HStack(spacing: 8) { navigationButtons }
    }
  }

  private var title: some View {
    Text(monthTitle(viewModel.displayedMonth)).font(.title2.bold())
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityAddTraits(.isHeader)
  }

  @ViewBuilder private var navigationButtons: some View {
    let month = viewModel.displayedMonth
    Button(action: viewModel.showPreviousMonth) {
      Image(systemName: "chevron.backward").frame(width: 48, height: 48).contentShape(Rectangle())
    }
    .disabled(month.previous == month)
    .accessibilityLabel(Text("calendar.prev \(monthTitle(month.previous))"))
    .accessibilityIdentifier("calendar.prev")
    Button(action: viewModel.showNextMonth) {
      Image(systemName: "chevron.forward").frame(width: 48, height: 48).contentShape(Rectangle())
    }
    .disabled(month.next == month)
    .accessibilityLabel(Text("calendar.next \(monthTitle(month.next))"))
    .accessibilityIdentifier("calendar.next")
    Button(action: viewModel.showToday) {
      Text("calendar.today").font(.body.weight(.semibold)).padding(.horizontal, 14)
        .frame(minWidth: 48, minHeight: 48)
        .overlay(Capsule().strokeBorder(Palette.border, lineWidth: 1.5))
        .contentShape(Capsule())
    }
    .accessibilityIdentifier("calendar.today")
  }

  /// The month grid when 384 pt plus 3 pt insets fit across the screen; otherwise the strip.
  /// Accessibility text sizes always get the strip. The picker spans the 24 pt side padding
  /// so the grid fits on 390 pt and wider phones.
  @ViewBuilder private var dayPicker: some View {
    if dynamicTypeSize.isAccessibilitySize {
      strip
    } else {
      ViewThatFits(in: .horizontal) {
        CalendarMonthView(
          month: viewModel.displayedMonth, selectedDay: viewModel.selectedDay,
          today: viewModel.today,
          firstWeekday: calendar.firstWeekday, timeZone: viewModel.timeZone,
          badge: viewModel.badge(for:), onSelectDay: viewModel.select(day:)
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

  @ViewBuilder private var syncNote: some View {
    Group {
      switch viewModel.syncStatus {
      case .localOnly:
        Label("calendar.notice", systemImage: "info.circle")
      case .savedLocally:
        Label("calendar.sync.local", systemImage: "checkmark.circle")
      case .loading:
        HStack(spacing: 12) {
          ProgressView()
          Text("calendar.sync.loading")
        }
      case .saved:
        Label("calendar.sync.saved", systemImage: "checkmark.icloud")
      case .savedOnDevice:
        Label("calendar.sync.pending", systemImage: "icloud.slash")
      case .failed:
        VStack(alignment: .leading, spacing: 12) {
          Label("calendar.sync.failed", systemImage: "exclamationmark.circle")
          if viewModel.canRetrySync {
            Button("calendar.sync.retry", action: viewModel.retrySync)
              .buttonStyle(ActionStyle(primary: false))
              .accessibilityIdentifier("calendar.sync.retry")
          }
        }
      }
    }
    .font(.subheadline).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("calendar.sync")
  }

  private var bulkButton: some View {
    let action = viewModel.bulkAction
    let weekday = viewModel.selectedDay.formatted(
      { $0.weekday(.abbreviated) }, locale: locale, timeZone: viewModel.timeZone)
    return Button(action: viewModel.performBulkAction) {
      if viewModel.isBusyMode {
        Text(action == .clear ? "calendar.busy.clear" : "calendar.busy.all")
      } else {
        Text(action == .clear ? "calendar.clear \(weekday)" : "calendar.selectAll \(weekday)")
      }
    }
    .buttonStyle(ActionStyle(primary: false))
    .disabled(action == .unavailable)
    .accessibilityIdentifier("calendar.selectAll")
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
