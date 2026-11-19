import OverlapCore
import SwiftUI

/// T-20 destination; T-21/T-22 replace its availability notice with the shared grid.
/// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-session-routing.md.
struct SessionEntryView: View {
  @State private var model: SessionEntryViewModel
  @State private var retry = 0
  @Binding var path: [Route]
  private let userID: String

  init(services: AppServices, userID: String, sessionID: String, path: Binding<[Route]>) {
    _model = State(
      initialValue: SessionEntryViewModel(services: services, userID: userID, sessionID: sessionID))
    self.userID = userID
    _path = path
  }

  var body: some View {
    Page {
      if let session = model.session {
        Text(verbatim: session.name).font(.title2.bold()).accessibilityAddTraits(.isHeader)
          .accessibilityIdentifier("session.name")
        Card {
          Text("session.entry.code").font(.subheadline).foregroundStyle(.secondary)
          Text(verbatim: session.code).font(.title2.monospaced().bold()).tracking(4)
            .textSelection(.enabled).accessibilityIdentifier("session.code")
          Text("session.entry.members \(session.participantIds.count)")
            .accessibilityIdentifier("session.participants")
          if session.hostId == userID {
            Label("session.entry.host", systemImage: "person.crop.circle.badge.checkmark")
          }
        }
        Note(text: String(localized: "session.entry.unavailable"))
          .accessibilityIdentifier("session.availabilityUnavailable")
      } else if model.isLoading {
        ProgressView("session.entry.loading").frame(maxWidth: .infinity)
          .accessibilityIdentifier("session.loading")
      } else if let error = model.errorMessage {
        Note(text: error, symbol: "exclamationmark.circle").accessibilityIdentifier("session.error")
        Button("session.entry.retry") { retry += 1 }.buttonStyle(ActionStyle())
          .accessibilityIdentifier("session.retry")
      }
      if !model.isOnline {
        Note(
          text: model.session == nil
            ? String(localized: "session.entry.offlineEmpty")
            : String(localized: "session.entry.offlineCached"), symbol: "wifi.slash"
        ).accessibilityIdentifier("session.offline")
      }
      Button("session.entry.home") { path = [] }.buttonStyle(ActionStyle(primary: false))
        .accessibilityIdentifier("session.home")
    }
    .navigationTitle("session.entry.title")
    .task(id: retry) { await model.load() }
    .task { await model.observeConnectivity() }
  }
}
