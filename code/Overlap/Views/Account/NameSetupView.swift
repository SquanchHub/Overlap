import SwiftUI

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
/// "What's your name?", shown the first time someone signs in, before Home (T-35, AC-18;
/// design.md §4.10). It can't be swiped away; the name can be changed later in Account.
struct NameSetupView: View {
  @Bindable var model: ProfileViewModel
  @FocusState private var focused: Bool

  var body: some View {
    NavigationStack {
      Page {
        Text("name.title").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
        Text("name.subtitle").foregroundStyle(Palette.secondaryInk)
        Field(title: String(localized: "name.label"), onTap: { focused = true }) {
          TextField("name.placeholder", text: $model.nameDraft)
            .textContentType(.name).textInputAutocapitalization(.words).submitLabel(.done)
            .focused($focused)
            .onSubmit { Task { await model.saveTapped() } }
            .accessibilityIdentifier("name.field")
        }
        .disabled(model.isSaving)
        Button {
          Task { await model.saveTapped() }
        } label: {
          if model.isSaving {
            ProgressView().tint(Palette.background).accessibilityLabel(Text("name.saving"))
          } else {
            Text("name.save")
          }
        }
        .buttonStyle(ActionStyle()).disabled(!model.canSave)
        .accessibilityIdentifier("name.save")
        if let message = model.errorMessage {
          Note(text: message, symbol: "exclamationmark.circle")
            .accessibilityIdentifier("name.error")
        }
      }
    }
    .interactiveDismissDisabled()
    .onAppear { focused = true }
  }
}
