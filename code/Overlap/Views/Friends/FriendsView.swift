import OverlapCore
import SwiftUI

// AI assistance: Claude (Claude Opus 5.5); see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
// Replaces the M1 mock Friends tab (design.md §4.9).
/// The Friends tab (T-35, AC-19; design.md §4.10): add a friend by their email, see friends by
/// name, start a session with one, or remove them.
struct FriendsView: View {
  @State private var model: FriendsViewModel
  @State private var pendingRemoval: UserProfile?
  @FocusState private var emailFocused: Bool
  @Binding var path: [Route]

  init(services: AppServices, userID: String, path: Binding<[Route]>) {
    _model = State(initialValue: FriendsViewModel(userID: userID, services: services))
    _path = path
  }

  var body: some View {
    @Bindable var model = model
    Page {
      Text("friends.title").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
      Text("friends.subtitle").foregroundStyle(Palette.secondaryInk)
      Field(title: String(localized: "friends.emailLabel"), onTap: { emailFocused = true }) {
        TextField("friends.emailPlaceholder", text: $model.email)
          .keyboardType(.emailAddress).textContentType(.emailAddress)
          .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.done)
          .focused($emailFocused)
          .onSubmit { Task { await model.addTapped() } }
          .accessibilityIdentifier("friends.email")
      }
      .disabled(model.isAdding)
      Button {
        Task { await model.addTapped() }
      } label: {
        if model.isAdding {
          ProgressView().tint(Palette.background).accessibilityLabel(Text("friends.adding"))
        } else {
          Text("friends.add")
        }
      }
      .buttonStyle(ActionStyle()).disabled(!model.canAdd)
      .accessibilityIdentifier("friends.add")
      if let error = model.errorMessage {
        Note(text: error, symbol: "exclamationmark.circle").accessibilityIdentifier("friends.error")
      } else if let message = model.message {
        Note(text: message, symbol: "checkmark.circle").accessibilityIdentifier("friends.message")
      }

      SectionTitle(text: String(localized: "friends.listTitle"))
      switch model.loadState {
      case .loading:
        ProgressView().accessibilityLabel(Text("friends.loading"))
      case .failed:
        Text("friends.loadFailed").font(.subheadline).foregroundStyle(Palette.secondaryInk)
      case .loaded where model.friends.isEmpty:
        Card {
          Label("friends.emptyTitle", systemImage: "person.2").font(.headline)
          Text("friends.emptyNote").font(.subheadline).foregroundStyle(Palette.secondaryInk)
        }
        .accessibilityIdentifier("friends.empty")
      case .loaded:
        Card {
          ForEach(Array(model.friends.enumerated()), id: \.element.userId) { index, friend in
            row(friend, index: index)
          }
        }
      }
      Button("Start a session") { path.append(.start([])) }.buttonStyle(ActionStyle(primary: false))
    }
    .navigationTitle("friends.title")
    .task { await model.start() }
    .confirmationDialog(
      Text("friends.remove.title"),
      isPresented: Binding(
        get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } }),
      titleVisibility: .visible, presenting: pendingRemoval
    ) { friend in
      Button("friends.remove.confirm", role: .destructive) {
        Task { await model.removeTapped(id: friend.userId) }
      }
      Button("friends.remove.cancel", role: .cancel) {}
    } message: { friend in
      Text("friends.remove.message \(friend.displayName)")
    }
  }

  /// A friend's name, a **Plan** button that starts a session with them picked, and remove.
  private func row(_ friend: UserProfile, index: Int) -> some View {
    AdaptiveStack(spacing: 12) {
      Label {
        Text(verbatim: friend.displayName).font(.body.weight(.semibold))
      } icon: {
        Image(systemName: "person.crop.circle").accessibilityHidden(true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityIdentifier("friends.row.\(index)")
      Button {
        path.append(.start([friend.userId]))
      } label: {
        Text("friends.plan").tapTarget()
      }
      .accessibilityLabel(Text("friends.plan.a11y \(friend.displayName)"))
      .accessibilityIdentifier("friends.row.\(index).plan")
      Button {
        pendingRemoval = friend
      } label: {
        Image(systemName: "person.badge.minus").tapTarget()
      }
      .accessibilityLabel(Text("friends.remove.a11y \(friend.displayName)"))
      .accessibilityIdentifier("friends.row.\(index).remove")
      .disabled(model.removingID != nil)
    }
  }
}
