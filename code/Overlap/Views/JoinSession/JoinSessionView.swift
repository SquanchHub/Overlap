import SwiftUI

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-join-session.md.
// T-29 (tap anywhere in the code box): docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.
struct JoinSessionView: View {
  @State private var model: JoinSessionViewModel
  private let onJoin: (String) -> Void
  @FocusState private var codeFocused: Bool

  init(
    services: AppServices, userID: String, initialCode: String, onJoin: @escaping (String) -> Void
  ) {
    self.onJoin = onJoin
    _model = State(
      initialValue: JoinSessionViewModel(
        services: services, userID: userID, initialCode: initialCode))
  }

  var body: some View {
    @Bindable var model = model
    Page {
      if let session = model.joinedSession {
        Label("join.success", systemImage: "checkmark.circle").font(.headline)
          .accessibilityIdentifier("join.success")
        Card {
          Text(verbatim: session.name).font(.title2.bold())
          Text(verbatim: session.code).font(.title3.monospaced())
        }
      } else {
        Text("join.instructions").foregroundStyle(Palette.secondaryInk)
        Field(title: String(localized: "join.codeLabel"), onTap: { codeFocused = true }) {
          TextField("join.codePlaceholder", text: $model.code)
            .font(.title2.monospaced().weight(.semibold)).tracking(3)
            .textInputAutocapitalization(.characters).autocorrectionDisabled().submitLabel(.go)
            .focused($codeFocused)
            .accessibilityIdentifier("join.code")
            .onSubmit { Task { await model.joinTapped() } }
        }.disabled(model.isLoading)
        Button {
          Task { await model.joinTapped() }
        } label: {
          if model.isLoading {
            ProgressView().tint(Palette.background).accessibilityLabel(Text("join.joining"))
          } else {
            Text("join.submit")
          }
        }
        .buttonStyle(ActionStyle()).disabled(!model.canJoin)
        .accessibilityIdentifier("join.submit")
        if let message = model.errorMessage {
          Note(text: message, symbol: "exclamationmark.circle")
            .accessibilityIdentifier("join.error")
        } else if !model.isOnline {
          Note(text: String(localized: "join.offline"), symbol: "wifi.slash")
            .accessibilityIdentifier("join.offline")
        }
      }
    }
    .navigationTitle("join.title")
    .onChange(of: model.code) { _, value in
      if value != value.uppercased() { model.code = value.uppercased() }
    }
    .onChange(of: model.joinedSessionID) { _, id in
      if let id { onJoin(id) }
    }
    .task { await model.observeConnectivity() }
  }
}
