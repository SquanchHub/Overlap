import OverlapCore
import SwiftUI

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.

/// The shared Session screen for hosts and participants (T-22, design.md §2.2): mark and
/// confirm your times in **My Times**, and see everyone's live counts in **Group**.
///
/// Not here yet, each added by its own task: recommendations (T-26), calendar import (T-25),
/// and the final-time banner and picking (T-27). A final time set elsewhere is still outlined.
struct SessionView: View {
  @State private var model: SessionViewModel
  @Binding var path: [Route]
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  /// Built once per grid; its labels are reused on every redraw.
  @State private var formatter: SessionGridFormatter?
  private let services: AppServices

  init(services: AppServices, userID: String, sessionID: String, path: Binding<[Route]>) {
    self.services = services
    _model = State(
      initialValue: SessionViewModel(sessionID: sessionID, userID: userID, services: services))
    _path = path
  }

  var body: some View {
    content
      .navigationTitle("session.title")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("session.home") { path = [] }.accessibilityIdentifier("session.home")
        }
      }
      // A new ViewModel (Try Again) restarts listening.
      .task(id: ObjectIdentifier(model)) { await model.start() }
      .onChange(of: model.session?.grid, initial: true) { _, grid in
        formatter = grid.map { SessionGridFormatter(grid: $0) }
      }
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
    return VStack(alignment: .leading, spacing: 12) {
      header(session, formatter: formatter).padding(.horizontal, 16)
      Picker("session.mode", selection: $model.mode) {
        Text("session.mode.mine").tag(SessionViewModel.Mode.mine)
        Text("session.mode.group").tag(SessionViewModel.Mode.group)
      }
      .pickerStyle(.segmented)
      .padding(.horizontal, 16)
      .accessibilityIdentifier("session.mode")
      if session.grid.isValid {
        let state = { (slot: Int) in cellState(slot, session: session, formatter: formatter) }
        if dynamicTypeSize.isAccessibilitySize {
          SessionDayListView(formatter: formatter, state: state, onTap: model.cellTapped)
        } else {
          SessionGridView(formatter: formatter, state: state, onTap: model.cellTapped)
        }
      } else {
        Note(text: String(localized: "session.error.loadFailed"), symbol: "exclamationmark.circle")
          .padding(.horizontal, 16)
        Spacer()
      }
    }
    .padding(.top, 8)
    .safeAreaInset(edge: .bottom) { bottomBar }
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
      HStack(spacing: 12) {
        Text("session.codeLabel \(session.code)")
          .font(.subheadline.monospaced())
          .textSelection(.enabled)
          .accessibilityLabel(
            Text("session.codeLabel \(session.code.map(String.init).joined(separator: " "))")
          )
          .accessibilityIdentifier("session.code")
        ShareLink(item: InviteLink.message(eventName: session.name, code: session.code)) {
          Label("session.invite", systemImage: "square.and.arrow.up").font(.subheadline)
        }
        .frame(minHeight: 44)
        .accessibilityIdentifier("session.invite")
      }
      Text("session.responded \(model.group.respondedCount) \(model.group.participantCount)")
        .font(.subheadline).foregroundStyle(.secondary)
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

  private var bottomBar: some View {
    VStack(spacing: 10) {
      Text(statusText).font(.subheadline).foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("session.status")
      if model.mode == .mine {
        Button("session.confirm") { model.confirmTapped() }
          .buttonStyle(ActionStyle())
          .disabled(!model.canConfirm)
          .opacity(model.canConfirm ? 1 : 0.45)
          .accessibilityIdentifier("session.confirm")
      }
    }
    .padding(16)
    .background(Palette.background)
    .overlay(alignment: .top) { Divider() }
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
      hasStarted: formatter.hasStarted(slot, now: .now))
  }
}
