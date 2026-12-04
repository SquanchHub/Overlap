import SwiftUI

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.
// T-35 (your name): Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.

struct AccountView: View {
  @EnvironmentObject private var backend: SessionStore
  @Environment(ProfileViewModel.self) private var profile: ProfileViewModel?
  var body: some View {
    Page {
      VStack(alignment: .leading, spacing: 6) {
        Text(verbatim: profile?.displayName ?? backend.firstName).font(.title2.bold())
        Text(backend.email ?? backend.userID).foregroundStyle(Palette.secondaryInk)
      }
      if let profile { NameEditor(model: profile) }
      SectionTitle(text: "Privacy")
      Card {
        Label("Only busy or free", systemImage: "lock.shield").font(.headline)
        Text("People in your sessions see your availability, never event titles.").font(
          .subheadline
        ).foregroundStyle(Palette.secondaryInk)
      }
      SectionTitle(text: "Appearance")
      Card {
        ForEach(["Light", "Dark", "Match iPhone"], id: \.self) { option in
          Button {
            backend.appearance = option
          } label: {
            HStack {
              Text(option)
              Spacer()
              Image(systemName: backend.appearance == option ? "largecircle.fill.circle" : "circle")
            }.frame(minHeight: 48)
          }.accessibilityAddTraits(backend.appearance == option ? .isSelected : [])
        }
      }
      Card {
        Toggle("Remind me before events", isOn: $backend.reminders).frame(minHeight: 48)
        Text("Show a reminder 15 minutes before an event.").font(.subheadline).foregroundStyle(
          Palette.secondaryInk)
      }
      Button("Sign out") { backend.signOut() }.buttonStyle(ActionStyle(primary: false))
    }.navigationTitle("Account & privacy")
  }
}

/// T-35 (AC-18): change the name friends see.
private struct NameEditor: View {
  @Bindable var model: ProfileViewModel
  @FocusState private var focused: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Field(title: String(localized: "account.nameLabel"), onTap: { focused = true }) {
        TextField("name.placeholder", text: $model.nameDraft)
          .textContentType(.name).textInputAutocapitalization(.words).submitLabel(.done)
          .focused($focused)
          .onSubmit { Task { await model.saveTapped() } }
          .accessibilityIdentifier("account.name")
      }
      .disabled(model.isSaving)
      Text("account.nameNote").font(.subheadline).foregroundStyle(Palette.secondaryInk)
      Button("account.saveName") { Task { await model.saveTapped() } }
        .buttonStyle(ActionStyle(primary: false)).disabled(!model.canSave)
        .accessibilityIdentifier("account.saveName")
      if let message = model.errorMessage {
        Note(text: message, symbol: "exclamationmark.circle")
          .accessibilityIdentifier("account.nameError")
      }
    }
  }
}
