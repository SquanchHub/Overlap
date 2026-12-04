import OverlapCore
import SwiftUI

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-start-session.md.
// T-29 (48 pt Copy button): docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.
// T-35 (adding friends): Claude (Claude Opus 5.5); see
// docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
struct StartSessionView: View {
  @State private var model: StartSessionViewModel
  private let onOpen: (String) -> Void
  @FocusState private var nameFocused: Bool

  init(
    services: AppServices, userID: String, busyStore: any DayMarksStore,
    friendIDs: Set<String> = [], onOpen: @escaping (String) -> Void
  ) {
    self.onOpen = onOpen
    _model = State(
      initialValue: StartSessionViewModel(
        services: services, userID: userID, busyStore: busyStore, selectedFriendIDs: friendIDs))
  }

  var body: some View {
    @Bindable var model = model
    Page {
      if let session = model.createdSession {
        Text(verbatim: session.name).font(.title2.bold()).accessibilityAddTraits(.isHeader)
        Card {
          Text("start.codeLabel").font(.subheadline).foregroundStyle(Palette.secondaryInk)
          Text(verbatim: session.code).font(.largeTitle.monospaced().bold()).tracking(4)
            .textSelection(.enabled)
            .accessibilityIdentifier("start.code")
            .accessibilityLabel(
              Text(verbatim: session.code.map(String.init).joined(separator: " ")))
          Button {
            UIPasteboard.general.string = session.code
          } label: {
            Text("start.copy").tapTarget()
          }
          .accessibilityIdentifier("start.copy")
        }
        ShareLink(item: InviteLink.message(eventName: session.name, code: session.code)) {
          Label("start.invite", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(ActionStyle()).accessibilityIdentifier("start.invite")
        if !model.addedFriends.isEmpty {
          Card {
            Text("start.friends.added").font(.headline)
            ForEach(model.addedFriends) { friend in
              Label(friend.displayName, systemImage: "person.crop.circle.badge.checkmark")
            }
          }
          .accessibilityElement(children: .contain)
          .accessibilityIdentifier("start.friends.added")
        }
        if model.failedFriendCount > 0 {
          Note(
            text: String(localized: "start.friends.failed \(model.failedFriendCount)"),
            symbol: "exclamationmark.circle"
          )
          .accessibilityIdentifier("start.friends.failed")
        }
        Button("start.open") { onOpen(session.id) }
          .buttonStyle(ActionStyle(primary: false)).accessibilityIdentifier("start.open")
        Text("start.createdNote").font(.subheadline).foregroundStyle(Palette.secondaryInk)
      } else {
        Field(title: String(localized: "start.nameLabel"), onTap: { nameFocused = true }) {
          TextField("start.namePlaceholder", text: $model.name)
            .textInputAutocapitalization(.sentences).submitLabel(.done)
            .focused($nameFocused)
            .accessibilityIdentifier("start.name")
        }.disabled(model.isLoading)
        DatePicker(
          "start.dateLabel", selection: $model.startDate,
          in: Calendar.current.startOfDay(for: .now)..., displayedComponents: .date
        ).padding(16).background(Palette.surface, in: RoundedRectangle(cornerRadius: 14))
          .accessibilityIdentifier("start.date").disabled(model.isLoading)
        Text("start.gridNote").font(.subheadline).foregroundStyle(Palette.secondaryInk)
        Card {
          Toggle("start.calendar.use", isOn: $model.useCalendar)
            .accessibilityIdentifier("start.calendar.use")
            .disabled(model.isLoading)
          if model.useCalendar {
            switch model.calendarStatus {
            case .loading:
              Text("start.calendar.loading")
            case .failed:
              Text("start.calendar.failed")
            default:
              if model.busyCount > 0 {
                Text("start.calendar.count \(model.busyCount)")
              } else {
                Text("start.calendar.empty")
              }
            }
          }
        }
        friendPicker
        Button {
          Task { await model.createTapped() }
        } label: {
          if model.isLoading {
            ProgressView().tint(Palette.background).accessibilityLabel(Text("start.creating"))
          } else {
            Text("start.create")
          }
        }
        .buttonStyle(ActionStyle()).disabled(!model.canCreate)
        .accessibilityIdentifier("start.create")
        if let message = model.errorMessage {
          Note(text: message, symbol: "exclamationmark.circle")
            .accessibilityIdentifier("start.error")
        } else if !model.isOnline {
          Note(text: String(localized: "start.offline"), symbol: "wifi.slash")
            .accessibilityIdentifier("start.offline")
        }
      }
    }
    .navigationTitle("start.title")
    .task { await model.observeConnectivity() }
    .task { await model.observeFriends() }
  }

  /// T-35 (AC-20): pick friends to add as participants when the session is created.
  @ViewBuilder private var friendPicker: some View {
    SectionTitle(text: String(localized: "start.friends.title"))
    if model.friends.isEmpty {
      Text("start.friends.empty").font(.subheadline).foregroundStyle(Palette.secondaryInk)
        .accessibilityIdentifier("start.friends.empty")
    } else {
      Card {
        ForEach(Array(model.friends.enumerated()), id: \.element.userId) { index, friend in
          let selected = model.selectedFriendIDs.contains(friend.userId)
          Button {
            model.toggleFriend(id: friend.userId)
          } label: {
            HStack {
              Text(verbatim: friend.displayName)
              Spacer()
              Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .accessibilityHidden(true)
            }
            .frame(minHeight: 48).contentShape(Rectangle())
          }
          .accessibilityAddTraits(selected ? .isSelected : [])
          .accessibilityIdentifier("start.friend.\(index)")
          .disabled(model.isLoading)
        }
      }
      Text("start.friends.note").font(.subheadline).foregroundStyle(Palette.secondaryInk)
    }
  }
}
