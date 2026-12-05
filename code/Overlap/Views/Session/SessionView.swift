import OverlapCore
import SwiftUI

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md
// and docs/ai-assistance/2026-11-19-arsalan-ahmad-t26-recommended-times.md (recommendations).
// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-pick-time.md.

// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-final-time-banner.md.

// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-add-to-calendar.md.

// T-25a calendar import: Claude Code (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.

// T-29 accessibility pass (48 pt mode switch and links, one scrolling page at accessibility
// text sizes): Claude Code (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// The shared Session screen for hosts and participants (T-22, design.md §2.2): mark and
/// confirm your times in **My Times**, and see everyone's live counts and the recommended
/// times (T-26) in **Group**.
///
/// Hosts can pick and confirm a final time from Group mode (T-27). **Import from Calendar**
/// fills My Times from the device calendar (T-25a).
struct SessionView: View {
  @State private var model: SessionViewModel
  @Binding var path: [Route]
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  /// Built once per grid; its labels are reused on every redraw.
  @State private var formatter: SessionGridFormatter?
  @State private var calendarEvent: SessionCalendarEvent?
  @State private var isShowingRemoval = false
  @State private var isShowingRemovalError = false
  private let services: AppServices

  init(services: AppServices, userID: String, sessionID: String, path: Binding<[Route]>) {
    self.services = services
    _model = State(
      initialValue: SessionViewModel(sessionID: sessionID, userID: userID, services: services))
    _path = path
  }

  var body: some View {
    content
      .disabled(model.isRemoving)
      .navigationTitle("session.title")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItemGroup(placement: .topBarTrailing) {
          if model.loadState == .loaded {
            Menu {
              Button(role: .destructive) {
                isShowingRemoval = true
              } label: {
                Text(removalTitle)
              }
              .accessibilityIdentifier("session.remove")
            } label: {
              Image(systemName: "ellipsis.circle").tapTarget()
            }
            .accessibilityLabel(Text("session.actions"))
            .disabled(model.isRemoving)
          }
          Button("session.home") { path = [] }.accessibilityIdentifier("session.home")
        }
      }
      .alert(Text(removalTitle), isPresented: $isShowingRemoval) {
        Button(role: .destructive) {
          let action: SessionRemoval = model.isHost ? .delete : .leave
          Task {
            if await model.removeSession(action) {
              path = []
            } else {
              isShowingRemovalError = true
            }
          }
        } label: {
          Text(removalTitle)
        }
        Button("session.final.cancel", role: .cancel) {}
      } message: {
        Text(model.isHost ? "session.delete.message" : "session.leave.message")
      }
      .alert("session.remove.failed.title", isPresented: $isShowingRemovalError) {
        Button("session.remove.ok", role: .cancel) {}
      } message: {
        Text(model.errorMessage ?? "")
      }
      // A new ViewModel (Try Again) restarts listening.
      .task(id: ObjectIdentifier(model)) { await model.start() }
      .onChange(of: model.session?.grid, initial: true) { _, grid in
        formatter = grid.map { SessionGridFormatter(grid: $0) }
      }
      .sheet(item: $calendarEvent) { event in
        SessionEventEditor(event: event)
      }
      .alert(
        Text("session.final.question \(pendingTimeDescription)"),
        isPresented: Binding(
          get: { model.pendingFinalSlot != nil },
          set: { if !$0 { model.cancelFinalSlot() } })
      ) {
        Button("session.final.set") { model.confirmFinalSlot() }
          .accessibilityIdentifier("session.final.set")
        Button("session.final.cancel", role: .cancel) { model.cancelFinalSlot() }
      }
      .alert(
        Text("session.import.replace.title"),
        isPresented: Binding(
          get: { model.pendingImport != nil },
          set: { if !$0 { model.cancelImportReplace() } })
      ) {
        Button("session.import.replace.confirm", role: .destructive) {
          model.confirmImportReplace()
        }
        .accessibilityIdentifier("session.import.replace")
        Button("session.import.replace.cancel", role: .cancel) { model.cancelImportReplace() }
          .accessibilityIdentifier("session.import.keep")
      }
  }

  private var removalTitle: LocalizedStringKey {
    model.isHost ? "session.delete" : "session.leave"
  }

  private var pendingTimeDescription: String {
    guard let slot = model.pendingFinalSlot, let formatter,
      formatter.grid.isValid, (0..<formatter.grid.slotCount).contains(slot)
    else { return "" }
    return formatter.slotRangeDescription(slot) ?? ""
  }

  @ViewBuilder private var content: some View {
    switch model.loadState {
    case .loading:
      ProgressView("session.loading")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityIdentifier("session.loading")
    case .noAccess:
      Page {
        Text("session.error.noAccess").font(.headline).accessibilityIdentifier("session.noAccess")
      }
    case .failed:
      Page {
        Note(text: model.errorMessage ?? "", symbol: "exclamationmark.circle")
          .accessibilityIdentifier("session.error")
        if !model.isOnline { offlineBanner }
        Button("session.retry") {
          model = SessionViewModel(
            sessionID: model.sessionID, userID: model.userID, services: services)
        }
        .buttonStyle(ActionStyle())
        .accessibilityIdentifier("session.retry")
      }
    case .loaded:
      if let session = model.session { loaded(session) }
    }
  }

  private func loaded(_ session: Session) -> some View {
    let formatter =
      formatter.flatMap { $0.grid == session.grid ? $0 : nil }
      ?? SessionGridFormatter(grid: session.grid)
    let state = { (slot: Int) in cellState(slot, session: session, formatter: formatter) }
    // At accessibility text sizes the whole page scrolls as one, so the header and the
    // bottom bar can never cover the slots (T-29, AC-16).
    return Group {
      if dynamicTypeSize.isAccessibilitySize {
        ScrollView {
          VStack(alignment: .leading, spacing: 12) {
            top(session, formatter: formatter)
            if session.grid.isValid {
              SessionDayListView(formatter: formatter, state: state, onTap: model.cellTapped)
            } else {
              invalidGridNote
            }
            bottomBar(formatter: formatter)
          }
          .padding(.top, 8)
        }
      } else {
        VStack(alignment: .leading, spacing: 12) {
          top(session, formatter: formatter)
          if session.grid.isValid {
            SessionGridView(formatter: formatter, state: state, onTap: model.cellTapped)
          } else {
            invalidGridNote
            Spacer()
          }
        }
        .padding(.top, 8)
        .safeAreaInset(edge: .bottom) { bottomBar(formatter: formatter) }
      }
    }
  }

  @ViewBuilder private func top(_ session: Session, formatter: SessionGridFormatter) -> some View {
    header(session, formatter: formatter).padding(.horizontal, 16)
    if let slot = session.finalSlot, let time = formatter.slotRangeDescription(slot) {
      finalTimeBanner(time: time, session: session).padding(.horizontal, 16)
    }
    modeSwitch.padding(.horizontal, 16)
  }

  private var invalidGridNote: some View {
    Note(text: String(localized: "session.error.loadFailed"), symbol: "exclamationmark.circle")
      .padding(.horizontal, 16)
  }

  /// My Times and Group as two 48 pt buttons. The system segmented control is about 32 pt
  /// tall, below the 48 pt minimum (QR-03).
  private var modeSwitch: some View {
    HStack(spacing: 8) {
      modeButton(.mine, title: "session.mode.mine", id: "session.mode.mine")
      modeButton(.group, title: "session.mode.group", id: "session.mode.group")
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text("session.mode"))
    .accessibilityIdentifier("session.mode")
  }

  private func modeButton(
    _ mode: SessionViewModel.Mode, title: LocalizedStringKey, id: String
  ) -> some View {
    let selected = model.mode == mode
    return Button {
      model.mode = mode
    } label: {
      Text(title).font(.subheadline.weight(selected ? .bold : .regular))
        .multilineTextAlignment(.center)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(
          selected ? Palette.surface : Palette.background, in: RoundedRectangle(cornerRadius: 12)
        )
        .overlay(
          RoundedRectangle(cornerRadius: 12).strokeBorder(
            selected ? Palette.ink : Palette.border, lineWidth: selected ? 2 : 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(selected ? .isSelected : [])
    .accessibilityIdentifier(id)
  }

  private func finalTimeBanner(time: String, session: Session) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Label("session.final.time \(time)", systemImage: "checkmark.circle.fill")
        .font(.headline)
        .accessibilityIdentifier("session.final")
      Button {
        calendarEvent = SessionCalendarEvent(session: session)
      } label: {
        Text("session.addToCalendar").tapTarget()
      }
      .accessibilityIdentifier("session.addToCalendar")
      if model.isHost {
        Text("session.final.changeHint").font(.caption).foregroundStyle(Palette.secondaryInk)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(12)
    .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
  }

  private func header(_ session: Session, formatter: SessionGridFormatter) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .firstTextBaseline) {
          name(session)
          Spacer()
          if model.isHost { hostBadge }
        }
        VStack(alignment: .leading, spacing: 6) {
          name(session)
          if model.isHost { hostBadge }
        }
      }
      // The code and Invite stack at accessibility sizes so neither is cut off (T-29).
      let codeRow =
        dynamicTypeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
        : AnyLayout(HStackLayout(spacing: 12))
      codeRow {
        Text("session.codeLabel \(session.code)")
          .font(.subheadline.monospaced())
          .textSelection(.enabled)
          .accessibilityLabel(
            Text("session.codeLabel \(session.code.map(String.init).joined(separator: " "))")
          )
          .accessibilityIdentifier("session.code")
        ShareLink(item: InviteLink.message(eventName: session.name, code: session.code)) {
          Label("session.invite", systemImage: "square.and.arrow.up").font(.subheadline)
            .tapTarget()
        }
        .accessibilityIdentifier("session.invite")
      }
      Text("session.responded \(model.group.respondedCount) \(model.group.participantCount)")
        .font(.subheadline).foregroundStyle(Palette.secondaryInk)
        .accessibilityIdentifier("session.responded")
      if let zone = formatter.timeZoneName(device: .current) {
        Note(text: String(localized: "session.timeZone \(zone)"), symbol: "globe")
          .accessibilityIdentifier("session.timeZone")
      }
      if !model.isOnline { offlineBanner }
      if let error = model.errorMessage {
        Note(text: error, symbol: "exclamationmark.circle").accessibilityIdentifier("session.error")
      }
    }
  }

  private func name(_ session: Session) -> some View {
    Text(verbatim: session.name).font(.title2.bold())
      .accessibilityAddTraits(.isHeader)
      .accessibilityIdentifier("session.name")
  }

  private var hostBadge: some View {
    Label("session.host", systemImage: "person.crop.circle.badge.checkmark")
      .font(.subheadline.weight(.semibold))
      .accessibilityIdentifier("session.host")
  }

  private var offlineBanner: some View {
    Note(text: String(localized: "session.offline"), symbol: "wifi.slash")
      .accessibilityIdentifier("session.offline")
  }

  private func bottomBar(formatter: SessionGridFormatter) -> some View {
    VStack(spacing: 10) {
      if model.mode == .group { recommendations(formatter: formatter) }
      Text(statusText).font(.subheadline).foregroundStyle(Palette.secondaryInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("session.status")
      if model.mode == .mine {
        // AC-17: a plain note, not an alert, when calendar access is off.
        if model.calendarAccessDenied {
          Note(text: String(localized: "session.calendarNote"), symbol: "calendar.badge.minus")
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("session.calendarNote")
        }
        Button {
          Task { await model.importTapped() }
        } label: {
          Label("session.import", systemImage: "calendar.badge.plus")
        }
        .buttonStyle(ActionStyle(primary: false))
        .disabled(model.isImporting)
        .accessibilityHint(Text("session.import.hint"))
        .accessibilityIdentifier("session.import")
        Button("session.confirm") { model.confirmTapped() }
          .buttonStyle(ActionStyle())
          .disabled(!model.canConfirm)
          .accessibilityIdentifier("session.confirm")
      }
    }
    .padding(16)
    .background(Palette.background)
    .overlay(alignment: .top) { Divider() }
    // The grid scrolls under this bar; the accessibility audit test finds it by this id (T-29).
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("session.bottomBar")
  }

  /// Up to three recommended times in Group mode (T-26, AC-13; design.md §2.2), kept in the
  /// bottom bar so they stay visible while the grid scrolls.
  private func recommendations(formatter: SessionGridFormatter) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text("session.recommendations").font(.headline).accessibilityAddTraits(.isHeader)
      if model.group.respondedCount < 2 {
        Note(text: String(localized: "session.rec.needTwo"), symbol: "person.2")
          .accessibilityIdentifier("session.rec.needTwo")
      } else if model.recommendations.isEmpty {
        Note(text: String(localized: "session.rec.none"), symbol: "calendar.badge.exclamationmark")
          .accessibilityIdentifier("session.rec.none")
      } else {
        let total = model.group.participantCount
        ForEach(Array(model.recommendations.enumerated()), id: \.element.slot) { index, item in
          HStack(spacing: 12) {
            Text(
              "session.rec.row \(formatter.shortDescription(item.slot)) \(item.freeCount) \(total)"
            )
            .font(.subheadline.monospacedDigit())
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(
              Text(
                "session.rec.a11y \(formatter.slotDescription(item.slot)) \(item.freeCount) \(total)"
              )
            )
            .accessibilityIdentifier("session.rec.\(index)")
            if model.isHost {
              Button {
                model.pickTapped(slot: item.slot)
              } label: {
                Text("session.final.pick").tapTarget()
              }
              .disabled(!model.canPick(slot: item.slot))
              .accessibilityIdentifier("session.rec.\(index).pick")
            }
          }
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("session.recommendations")
  }

  private var statusText: LocalizedStringKey {
    switch model.syncStatus {
    case .notConfirmed: "session.status.notConfirmed"
    case .unconfirmedChanges: "session.status.unconfirmed"
    case .savedLocally: "session.status.savedLocally"
    case .saved: "session.status.saved"
    }
  }

  private func cellState(
    _ slot: Int, session: Session, formatter: SessionGridFormatter
  ) -> SessionCellState {
    SessionCellState(
      mode: model.mode, isSelected: model.draft.contains(slot),
      count: model.group.counts.indices.contains(slot) ? model.group.counts[slot] : 0,
      participantCount: model.group.participantCount, isFinal: session.finalSlot == slot,
      hasStarted: formatter.hasStarted(slot, now: .now), canPick: model.canPick(slot: slot))
  }
}
